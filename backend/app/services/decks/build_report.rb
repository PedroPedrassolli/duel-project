module Decks
  class BuildReport
    WEAK = -0.25

    def initialize(user, seeds:, picked:, theme:)
      @user = user
      @seeds = seeds
      @picked = picked
      @main = picked.reject { |traits, _copies| traits.extra? }
      @theme = theme
    end

    def to_h = { matching:, weak: weak?, stuck: stuck.map { |traits| traits.card.id }, missing: }

    private

    def matching = @picked.sum { |traits, copies| @theme.matches?(traits) ? copies : 0 }
    def weak? = @main.sum { |traits, copies| traits.quality * copies } < WEAK * @main.values.sum

    def stuck
      picks = ExtraPicks.new(@main)
      @seeds.select { |seed| seed.extra? ? !picks.possible?(seed) : absent(seed).any? }
    end

    def missing = Card.shown_to(@user).where(name: @seeds.flat_map { |seed| absent(seed) }).order(:name).pluck(:id)

    def absent(seed)
      others = @main.keys - [ seed ]
      gone = seed.needed.reject { |term| others.any? { |other| other.name.include?(term) } }
      seed.needs_all? || gone == seed.needed ? gone : []
    end
  end
end
