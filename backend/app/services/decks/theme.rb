module Decks
  class Theme
    CORE = 8
    CORE_EXTRA = 2
    ENOUGH = 5
    FULL = 24
    IN_BASE = 8
    CLOSEST = 800

    attr_reader :core

    def initialize(seeds, cards, ready)
      @seeds = seeds
      @era = seeds.map(&:era).max
      @cards = cards - seeds
      @ready = ready
      @affinity = Affinity.new(ready)
      @near = @cards.to_h { |traits| [ traits, average(seeds, traits) ] }
      @base = own_theme? ? [] : ready_deck
      @core = seeds + (@base.any? ? @base.max_by(CORE, &:quality) : closest)
      @points = @cards.reject { |traits| traits.era > @era && !own?(traits) }.max_by(CLOSEST) { |traits| @near[traits] + traits.quality }.to_h { |traits| [ traits, points_of(traits) ] }
    end

    def points(traits) = @points.fetch(traits) { @seeds.include?(traits) ? FULL : 0 }
    def candidates = @points.keys
    def matches?(traits) = @near.fetch(traits, 0) >= Affinity::ASKED_FOR
    def own?(traits) = @base.include?(traits) || @seeds.any? { |seed| @affinity.linked?(seed, traits) }

    private

    def own_theme?
      return true if @cards.count { |traits| @seeds.any? { |seed| @affinity.theme?(seed, traits) } } >= ENOUGH

      @seeds.any?(&:monster?) && @seeds.none? { |seed| @ready.share(seed.name).positive? }
    end

    def ready_deck
      worth = @cards.reject { |traits| traits.era > @era }.to_h { |traits| [ traits.name, traits.quality.clamp(0, 3) + 1 ] }
      names = @ready.best_for(@seeds.map(&:name), worth:)
      @cards.select { |traits| names.include?(traits.name) && traits.era <= @era }
    end

    def closest
      near = @cards.select { |traits| @near[traits] >= Affinity::ASKED_FOR }.sort_by { |traits| [ -@near[traits] - traits.quality, traits.name ] }
      extra, main = near.partition(&:extra?)
      main.first(CORE) + extra.first(CORE_EXTRA)
    end

    def points_of(traits)
      [ @near[traits] + average(core, traits) + (@base.include?(traits) ? IN_BASE : 0), FULL ].min
    end

    def average(group, traits) = group.sum { |other| other.equal?(traits) ? 0 : @affinity.between(other, traits) } / group.size.to_f
  end
end
