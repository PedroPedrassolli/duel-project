module Decks
  module Era
    module_function

    def json(deck, user)
      return {} unless NewEras.open_to?(user) && deck.deck_cards.any?

      { era: of(deck.deck_cards.map { |row| row.card.era }, user) }
    end

    def of(eras, user) = DmEra.shown(newest(eras) || DmEra::JOINED, DmEra.open_to?(user))

    def newest(eras) = eras.max_by { |era| Card::ERAS.index(era) }

    def behind(deck, rival) = [ Card::ERAS.index(rival) - Card::ERAS.index(deck), 0 ].max
  end
end
