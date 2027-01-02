module Decks
  class ExtraPlan
    SUMMON = 5
    OWN = 2
    FREE_REPEATS = 2

    def initialize(seeds, stock, theme, points, needed = [])
      @seeds, @mains = seeds.partition(&:extra?)
      @cards = theme.candidates.select(&:extra?) | @seeds
      @stock = stock
      @theme = theme
      @points = points
      @needed = needed
    end

    def worth = @worth ||= groups.flatten.index_with { |traits| @theme.ours?(traits) || @needed.include?(traits) ? SUMMON : 0 }

    def picks(deck, room)
      ready = invoked(deck)
      plan = @theme.bases | deck.keys.flat_map { |traits| asked_by(traits, ready) } | ready.select { |traits| @theme.ours?(traits) }
      best(plan | ExtraTools.new(@theme, deck).best(ready - plan, plan.size + @seeds.size), room)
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

    def invocable = pendulum&.enough? && @seeds.none?(&:link) ? @cards.reject(&:link) : @cards
    def groups = @groups ||= ExtraPicks.new(@stock).then { |all| invocable.group_by(&:summoning).values.select { |cards| all.possible?(cards.first) } }

    def invoked(deck)
      main = ExtraPicks.new(deck)
      groups.select { |cards| main.likely?(cards.first) }.flatten.without(*@seeds).sort_by { |traits| rank(traits) }.reverse
    end

    def best(cards, room)
      picked = cards.first(room)
      lonely = picked.select { |traits| lonely?(traits, picked) }
      lonely.empty? ? picked : best(cards - lonely, room)
    end

    def lonely?(traits, picked)
      helper = traits.parts.helper
      helper && (picked | @seeds).none? { |other| other != traits && helper.met_by?(other) }
    end

    def asked_by(traits, ready)
      helped = traits.fusion_spell? ? ready.select { |extra| extra.parts.fused_by?(traits) } : ready
      traits.purpose.requests.select { |request| request.extra? || request.specific? }.filter_map { |request| helped.find { |extra| request.met_by?(extra) } }
    end

    def rank(traits) = [ @points.of(traits) + (@theme.ours?(traits) ? OWN : 0), traits.name ]
  end
end
