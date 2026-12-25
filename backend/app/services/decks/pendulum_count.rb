module Decks
  class PendulumCount
    BODIES = 2
    PIECES = 5
    ENOUGH_SCALES = 6
    ENOUGH_BODIES = 10

    attr_reader :low, :high, :bodies, :finds_low, :finds_high, :pieces

    def initialize(low = 0, high = 0, bodies = 0, finds_low = 0, finds_high = 0, pieces = 0)
      @low = low
      @high = high
      @bodies = bodies
      @finds_low = finds_low
      @finds_high = finds_high
      @pieces = pieces
    end

    def plus(other, copies = 1)
      self.class.new(low + (other.low * copies), high + (other.high * copies), bodies + (other.bodies * copies),
                     finds_low + (other.finds_low * copies), finds_high + (other.finds_high * copies), pieces + (other.pieces * copies))
    end

    def chance = Math.sqrt(some(1, low + [ finds_low, low ].min) * some(1, high + [ finds_high, high ].min) * some(BODIES, bodies) * some(PIECES, pieces))
    def enough? = low >= ENOUGH_SCALES && high >= ENOUGH_SCALES && bodies >= ENOUGH_BODIES
    def to_a = [ low, high, bodies, finds_low, finds_high, pieces ]

    private

    def some(amount, copies) = Needs::CHANCES[amount][copies.clamp(amount, Needs::DECK)]
  end
end
