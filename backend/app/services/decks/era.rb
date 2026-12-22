module Decks
  module Era
    module_function

    def json(deck, user)
      return {} unless NewEras.open_to?(user) && deck.deck_cards.any?

      { era: newest(deck.deck_cards.map { |row| row.card.era }) }
    end

    def of_codes(codes) = newest(Card.where(engine_code: codes).distinct.pluck(:era)) || Card::ERAS.first

    def newest(eras) = eras.max_by { |era| Card::ERAS.index(era) }

    def behind(deck, rival) = [ Card::ERAS.index(rival) - Card::ERAS.index(deck), 0 ].max
  end
end
