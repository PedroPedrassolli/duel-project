module Decks
  class PendulumSetup
    attr_reader :low, :high

    def self.all(cards)
      scales = cards.map(&:scale)
      values = scales.flat_map(&:values)
      lows, highs = values.map(&:number).uniq.partition { |number| Scale.low?(number) }
      windows = lows.product(highs).select { |low, high| high - low > 1 }
      companies = values.map(&:company).uniq.select { |company| usual?(company, cards) }
      limits(scales.map(&:only).uniq).map { |only| PendulumZone.new(only, companies) }.product(windows).map { |zone, (low, high)| new(low, high, zone) }
    end

    def self.usual?(company, cards) = company.empty? || cards.count { |traits| traits.named?(company) } * 2 >= cards.size
    def self.limits(only) = [ [] ] | only | only.combination(2).map { |one, other| one & other }

    def initialize(low, high, zone)
      @low = low
      @high = high
      @zone = zone
    end

    def low?(traits) = @zone.numbers(traits).any? { |number| number <= low }
    def high?(traits) = @zone.numbers(traits).any? { |number| number >= high }
    def summons?(traits) = traits.level.to_i.between?(low + 1, high - 1) && @zone.summons?(traits)
    def uses?(traits) = low?(traits) || high?(traits) || summons?(traits)
  end
end
