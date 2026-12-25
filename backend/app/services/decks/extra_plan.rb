module Decks
  class ExtraPlan
    KINDS = 4
    SUMMON = 3
    PENDULUM = 20

    def initialize(seeds, stock, theme, points)
      @seeds = seeds.select(&:extra?)
      @cards = theme.candidates.select(&:extra?) | @seeds
      @stock = stock
      @theme = theme
      @points = points
    end

    def worth
      @worth ||= begin
        best = groups.map { |cards| cards.max_by { |traits| rank(traits) } }
        best = best.max_by(KINDS) { |traits| rank(traits) } | best.select { |traits| @theme.follows(traits) >= Theme::RELATED }
        groups.flatten.index_with { |traits| best.include?(traits) || @seeds.include?(traits) ? SUMMON * (1 + @theme.follows(traits)) : 0 }
      end
    end

    def picks(deck, room)
      main = ExtraPicks.new(deck)
      ready = groups.select { |cards| main.likely?(cards.first) }.flatten.without(*@seeds).sort_by { |traits| rank(traits) }.reverse
      (deck.keys.flat_map { |traits| asked_by(traits, ready) } | ready).first(room)
    end

    def pendulum
      cards = @theme.candidates.select { |traits| traits.card.scale && @theme.follows(traits) >= Theme::LINKED }
      choices = PendulumPlan.new(cards).choices
      choices.any? ? { Plan.new(choices, owner: nil) => PENDULUM } : {}
    end

    private

    def groups = @groups ||= ExtraPicks.new(@stock).then { |all| @cards.group_by(&:summoning).values.select { |cards| all.possible?(cards.first) } }
    def asked_by(traits, ready)
      helped = traits.fusion_spell? ? ready.select { |extra| Materials.new(extra).fused_by?(traits) } : ready
      traits.purpose.requests.select(&:extra?).filter_map { |request| helped.find { |extra| request.met_by?(extra) } }
    end

    def rank(traits) = [ @points.of(traits), traits.name ]
  end
end
