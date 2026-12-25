module Decks
  class PendulumPlan
    WORTH = 100
    WEAK_WORTH = 20
    MOST_SETUPS = 6
    BEST_CARDS = 24
    CORE_SCALES = 7

    def initialize(scales, stock:, points:, finders: scales, seeds: [], repeats: 1)
      @scales = scales.to_set
      @finders = finders.to_set
      @stock = stock
      @points = points
      @repeats = repeats
      @found = {}
      @roles = {}
      @same = {}
      @setups = best(for_seeds(PendulumSetup.all(scales), seeds))
      @counts = @setups.map { PendulumCount.new }
      forget
    end

    def possible? = @setups.any?
    def enough? = @enough ||= core.values.sum >= @repeats * core.size && @setups.any? { |setup| count(setup, @stock).enough? }
    def worth = enough? ? WORTH : WEAK_WORTH
    def likely? = chance >= Plan::LIKELY
    def scale?(traits) = @scales.include?(traits) && @setups.any? { |setup| setup.low?(traits) || setup.high?(traits) }
    def met(_traits) = []

    def add(traits, copies)
      @counts = @counts.zip(roles(traits)).map { |count, role| count.plus(role, copies) }
      forget
    end

    def chance = @chance ||= @counts.map(&:chance).max
    def gain(traits) = roles(traits).then { |roles| @gains[roles] ||= @counts.zip(roles).map { |count, role| count.plus(role).chance }.max - chance }

    def core
      @core ||= begin
        scales = @scales.select { |traits| @stock.key?(traits) }.sort_by { |traits| [ -@points.of(traits), traits.name ] }
        best_of(scales.select { |traits| @setups.first.low?(traits) }).merge(best_of(scales.select { |traits| @setups.first.high?(traits) }))
      end
    end

    private

    def for_seeds(setups, seeds)
      used = setups.index_with { |setup| seeds.count { |seed| setup.uses?(seed) } }
      setups.select { |setup| used[setup] == used.values.max }
    end

    def best(setups)
      worths = @stock.keys.index_with { |traits| @points.of(traits) }
      setups.max_by(MOST_SETUPS) do |setup|
        useful = @stock.select { |traits, _copies| setup.uses?(traits) }
        (WORTH * count(setup, useful).chance) + useful.flat_map { |traits, copies| [ worths[traits] ] * copies }.max(BEST_CARDS).sum
      end
    end

    def best_of(scales)
      room = CORE_SCALES
      scales.to_h { |traits| [ traits, [ @stock[traits], room ].min.tap { |copies| room -= copies } ] }.select { |_traits, copies| copies.positive? }
    end

    def count(setup, stock) = stock.reduce(PendulumCount.new) { |count, (traits, copies)| count.plus(role(setup, traits), copies) }
    def found(traits) = @found[traits] ||= @finders.include?(traits) && traits.searches.any? ? @scales.select { |scale| traits.finds?(scale) } : []

    def roles(traits)
      @roles[traits] ||= @setups.map { |setup| role(setup, traits) }.then { |roles| @same[roles.map(&:to_a)] ||= roles }
    end

    def role(setup, traits)
      scale = @scales.include?(traits)
      low, high = scale && setup.low?(traits), scale && setup.high?(traits)
      finds = [ :low?, :high? ].map { |edge| found(traits).any? { |other| setup.public_send(edge, other) } }
      body = setup.summons?(traits)
      PendulumCount.new(*[ low, high, body, *finds ].map { |yes| yes ? 1 : 0 }, [ low || high || (body && scale), finds.any? ].count(true))
    end

    def forget
      @chance = nil
      @gains = {}.compare_by_identity
    end
  end
end
