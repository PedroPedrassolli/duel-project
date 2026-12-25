module Decks
  class Groups
    SIZE = 12
    SMALLEST = 6

    def initialize(seeds, theme, stock, ready)
      @seeds = seeds
      @chosen = seeds.keys.map(&:name).then { |names| (names - Staples.points.keys).presence || names }
      @stock = stock
      @ready = ready
      @cards = theme.candidates - seeds.keys
    end

    def best(amount) = all.select { |group| group.cards.size >= SMALLEST }.max_by(amount) { |group| group.closeness * strength(group.cards) }

    private

    def all = ready + (monsters? ? races : grouped { |traits| traits.families } + grouped { |traits| [ traits.race ].compact })

    def monsters? = @seeds.keys.any?(&:monster?)

    def ready
      closest = @ready.decks.map { |names| (names & @chosen).size }.max
      return [] if closest.zero? && monsters?

      @ready.decks.select { |names| (names & @chosen).size == closest }
            .map { |names| Group.new(@cards.select { |traits| names.include?(traits.name) }, closest.zero? ? 1 : closest / @chosen.size.to_f) }
    end

    def races
      copies = @seeds.select { |seed, _copies| seed.monster? }.group_by { |seed, _copies| seed.race }.transform_values { |seeds| seeds.sum(&:last) }
      copies.map { |race, amount| Group.new(@cards.select { |traits| traits.race == race }, amount / copies.values.sum.to_f) }
    end

    def grouped(&)
      pairs = @cards.flat_map { |traits| yield(traits).map { |value| [ value, traits ] } }
      pairs.group_by(&:first).values.map { |same| Group.new(same.map(&:last), 1) }
    end

    def strength(cards) = cards.reject(&:extra?).map { |traits| Strength.of(traits) * @stock.copies(traits) }.max(SIZE).sum
  end
end
