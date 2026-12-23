require "test_helper"

class Decks::QualityTest < ActiveSupport::TestCase
  def monster(attack, level: 4, text: "", types: %w[Effect]) = Card.new(name: "Monstro", card_type: "Monster", monster_types: types, attack:, level:, text:)
  def spell(text) = Card.new(name: "Magia", card_type: "Spell", monster_types: [], text:)
  def of(card) = Decks::Quality.of(card)

  it "o monstro sem tributo vale pelo ataque" do
    assert_equal [ 2, 0, -2.5 ], [ of(monster(1800)), of(monster(1000)), of(monster(0)) ]
  end

  it "o tributo custa, e dois custam mais, menos para quem dispensa o tributo" do
    assert_equal [ -0.5, -2 ], [ of(monster(2400, level: 6)), of(monster(3000, level: 8)) ]
    assert_equal 2.75, of(monster(2100, level: 5, text: "If your opponent controls a monster and you control no monsters, you can Special Summon this card (from your hand)."))
    assert_equal 0, of(monster(1000, level: 8, types: %w[Fusion]))
  end

  it "comprar, buscar e destruir valem pontos" do
    assert_equal [ 1, -1, -1 ], [ of(spell("Draw 2 cards.")), of(spell("Add 1 Warrior monster from your Deck to your hand.")), of(spell("Destroy all monsters on the field.")) ]
    assert_equal 3, of(monster(1000, text: "Add 1 monster from your Deck to your hand."))
  end

  it "não atacar, se destruir e só ganhar vida tiram pontos" do
    assert_equal(-4, of(monster(1800, text: "This card cannot attack.")))
    assert_equal 2, of(monster(1800, text: "This card cannot attack directly."))
    assert_equal(-1, of(monster(1800, text: "During the End Phase: Destroy this card.")))
    assert_equal(-4, of(spell("Gain 1000 LP.")))
  end

  it "o texto do monstro normal é só história" do
    assert_equal 2, of(monster(1800, text: "Draw 2 cards.", types: %w[Normal]))
  end
end
