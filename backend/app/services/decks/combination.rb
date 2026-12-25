module Decks
  class Combination
    attr_reader :deck

    def initialize(points)
      @points = points
      @needs = points.keys.index_with { |traits| Needs.of(traits) }.compact_blank
      @found = @needs.transform_values { |needs| needs.index_with(0) }
      @answers = @needs.transform_values { {}.compare_by_identity }
      @deck = {}
    end

    def add(traits, copies)
      @deck[traits] = @deck.fetch(traits, 0) + copies
      @deck.delete(traits) if @deck[traits].zero?
      @needs.each_key { |card| answers(card, traits).each { |need| @found[card][need] += copies } }
    end

    def total = @deck.sum { |traits, copies| copies * value(traits) }

    def best(cards, worth:)
      helped = @deck.flat_map { |card, copies| @needs.fetch(card, []).map { |need| [ card, need, copies * relief(card, need) ] } }
      gains = cards.index_with { |traits| value(traits) + helped.sum { |card, need, points| answers(card, traits).include?(need) ? points : 0 } }
      gains.select { |_traits, gain| gain >= worth }.max_by { |traits, gain| [ gain, traits.name ] }&.first
    end

    private

    def value(traits) = @points.fetch(traits) - @found.fetch(traits, {}).sum { |_need, copies| Needs.missing(traits, copies) }
    def relief(card, need) = @found[card][need].then { |copies| Needs.missing(card, copies) - Needs.missing(card, copies + 1) }
    def answers(card, traits) = @answers[card][traits] ||= card.equal?(traits) ? [] : @needs[card].select { |need| Needs.answers?(need, card, traits) }
  end
end
