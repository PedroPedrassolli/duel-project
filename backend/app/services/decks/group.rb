module Decks
  class Group
    attr_reader :cards, :closeness

    def self.none = new([], 0)

    def initialize(cards, closeness)
      @cards = cards.to_set
      @closeness = closeness
    end

    def include?(traits) = @cards.include?(traits)
  end
end
