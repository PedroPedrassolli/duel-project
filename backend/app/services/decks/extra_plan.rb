module Decks
  class ExtraPlan
    KINDS = 4
    SUMMON = 3
    FREE_REPEATS = 2

    def initialize(seeds, stock, theme, points)
      @seeds, @mains = seeds.partition(&:extra?)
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
      return @pendulum if defined?(@pendulum)

      plans = [ pendulum_plan(own_scales), pendulum_plan(free_scales, repeats: FREE_REPEATS) ].select(&:possible?)
      @pendulum = plans.find(&:enough?) || plans.first
    end

    private

    def scales = @scales ||= @theme.candidates.select { |traits| traits.scale && !traits.extra? }
    def allies = @allies ||= @theme.candidates.select { |traits| @theme.follows(traits) >= Theme::ALLY }
    def own_scales = scales.select { |traits| chosen_scale? ? allies.include?(traits) : @theme.family?(traits) }
    def free_scales = chosen_scale? && !@theme.enough? ? scales.select { |traits| traits.scale.only.empty? } : []
    def pendulum_plan(scales, **) = PendulumPlan.new(scales, finders: allies, stock: @stock, points: @points, seeds: @mains, **)
    def chosen_scale? = @mains.any?(&:scale)

    def groups = @groups ||= ExtraPicks.new(@stock).then { |all| @cards.group_by(&:summoning).values.select { |cards| all.possible?(cards.first) } }
    def asked_by(traits, ready)
      helped = traits.fusion_spell? ? ready.select { |extra| Materials.new(extra).fused_by?(traits) } : ready
      traits.purpose.requests.select(&:extra?).filter_map { |request| helped.find { |extra| request.met_by?(extra) } }
    end

    def rank(traits) = [ @points.of(traits), traits.name ]
  end
end
