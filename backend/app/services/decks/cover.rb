module Decks
  module Cover
    SIZE = 3

    module_function

    def of(deck)
      rows = deck.deck_cards.select { |row| row.card&.image_code }
      rows.sort_by { |row| [ rank(row), -row.card.attack.to_i, row.card.name ] }.first(SIZE).map { |row| row.card.image_code }
    end

    def rank(row)
      return 0 if row.section == "main" && row.card.card_type == "Monster"

      row.section == "extra" ? 1 : 2
    end
  end
end
