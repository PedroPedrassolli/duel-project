module Decks
  class PendulumPlan
    MONSTERS = 2

    Scale = Data.define(:range) do
      def amount = 1
      def extra? = false
      def specific? = false
      def met_by?(traits) = range.cover?(traits.card.scale || Float::NAN)
    end

    Between = Data.define(:low, :high) do
      def amount = MONSTERS
      def extra? = false
      def specific? = false
      def met_by?(traits) = traits.monster? && !traits.needs_all? && traits.card.level.to_i.between?(low + 1, high - 1)
    end

    def initialize(cards)
      @scales = cards.filter_map { |traits| traits.card.scale }.uniq
    end

    def choices
      lows, highs = @scales.partition { |scale| scale <= Traits::LOW_SCALE }
      lows.product(highs).select { |low, high| high - low > 1 }.map { |low, high| [ Scale.new(..low), Scale.new(high..), Between.new(low, high) ] }
    end
  end
end
