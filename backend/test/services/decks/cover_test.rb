require "test_helper"

class Decks::CoverTest < ActiveSupport::TestCase
  def deck_with(rows)
    Deck.new.tap do |deck|
      rows.each { |card, section| deck.deck_cards.build(card:, section:, quantity: 1) }
    end
  end

  def card(name, image_code, card_type: "Monster", attack: nil) = Card.new(name:, image_code:, card_type:, attack:)

  it "mostra os 3 monstros do Main com mais ATK, depois o Extra e as magias, só cartas com imagem" do
    deck = deck_with([ [ card("Kuriboh", 1, attack: 300), "main" ], [ card("Dragão Branco", 2, attack: 3000), "main" ],
                       [ card("Sem imagem", nil, attack: 5000), "main" ], [ card("Polimerização", 3, card_type: "Spell"), "main" ],
                       [ card("Flame Wingman", 4, attack: 2100), "extra" ], [ card("Mago Negro", 5, attack: 2500), "main" ] ])

    _(Decks::Cover.of(deck)).must_equal [ 2, 5, 1 ]
  end

  it "completa com o Extra e as magias quando faltam monstros, e fica vazia sem cartas" do
    deck = deck_with([ [ card("Polimerização", 3, card_type: "Spell"), "main" ], [ card("Flame Wingman", 4, attack: 2100), "extra" ],
                       [ card("Kuriboh", 1, attack: 300), "main" ] ])

    _(Decks::Cover.of(deck)).must_equal [ 1, 4, 3 ]
    _(Decks::Cover.of(Deck.new)).must_equal []
  end
end
