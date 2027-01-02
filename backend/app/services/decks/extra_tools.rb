module Decks
  class ExtraTools
    FEWEST = 3

    def initialize(theme, deck)
      @plan = deck.select { |traits, _copies| traits.monster? && (theme.ours?(traits) || theme.asked?(traits)) }
    end

    def best(invoked, planned)
      useful = invoked.select { |traits| made_for_deck?(traits) || Staples.points.key?(traits.name) }
      useful.sort_by { |traits| [ made_for_deck?(traits) ? 0 : 1, -Staples.points.fetch(traits.name, 0), traits.name ] }.first([ FEWEST - planned, 0 ].max)
    end

    private

    def made_for_deck?(traits)
      asked = CardFilter.new(traits.materials)
      return false if traits.codes.any? || (asked.races + asked.attributes).empty?

      materials = @plan.sum { |card, copies| traits.parts.accepts?(card) ? copies : 0 }
      materials.positive? && materials * 2 >= @plan.values.sum
    end
  end
end
