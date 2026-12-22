module Decks
  module Era
    module_function

    def json(deck, user)
      return {} unless NewEras.open_to?(user) && deck.deck_cards.any?

      { era: deck.deck_cards.map { |row| row.card.era }.max_by { |era| Card::ERAS.index(era) } }
    end
  end
end
