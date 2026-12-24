require "test_helper"

class Decks::QualityTest < ActiveSupport::TestCase
  def monster(attack, level: 4, text: "", types: %w[Effect]) = Card.new(name: "Monstro", card_type: "Monster", monster_types: types, attack:, level:, text:)
  def spell(text, type: "Spell") = Card.new(name: "Magia", card_type: type, monster_types: [], text:)
  def of(card) = Decks::Quality.of(card)

  it "o monstro sem tributo vale pelo ataque, e o de ataque \"?\" fica no meio" do
    assert_equal [ 4, 0, -2, 0 ], [ of(monster(1900)), of(monster(1000)), of(monster(550)), of(monster(nil)) ]
  end

  it "um tributo só vale a pena de 2000 para cima, e dois custam mais" do
    assert_equal [ 2, 0, -2 ], [ 2400, 2000, 1500 ].map { |attack| of(monster(attack, level: 6)) }
    assert_equal [ -1, -2 ], [ 3000, 2000 ].map { |attack| of(monster(attack, level: 8)) }
    assert_equal 0, of(monster(1000, level: 8, types: %w[Fusion]))
  end

  it "o monstro grande que entra sozinho vale como um sem tributo" do
    assert_equal 5, of(monster(2300, level: 6, text: "If only your opponent controls a monster, you can Special Summon this card (from your hand)."))
    assert_equal 5, of(monster(2300, level: 6, text: "If you control no monsters, you can Normal Summon this card without Tributing."))
    assert_equal(-1, of(monster(3000, level: 8, text: "When a monster is flipped face-down, if you control no face-up monsters: You can Special Summon this card from your hand.")))
  end

  it "conta o ataque com que ele entra, não o que está escrito na carta" do
    assert_equal 4, of(monster(3000, level: 8, text: "You can Normal Summon this card without Tributing, but its original ATK becomes 1900."))
    assert_in_delta 1.78, of(monster(2800, level: 7, text: "You can Normal Summon this card without Tributing, but its original ATK and DEF become halved.")), 0.01
  end

  it "o que só entra com ajuda vale menos quando está sozinho" do
    commander = monster(2500, level: 6, text: "If you control an \"Archfiend\" card, you can Special Summon this card (from your hand).")

    assert_equal [ 5, 2 ], [ of(commander), Decks::Quality.alone(commander) ]
  end

  it "o que não pode ser invocado normalmente custa como dois tributos" do
    assert_equal(-2, of(monster(2000, text: "Cannot be Normal Summoned/Set. Must be Special Summoned by its own effect.")))
  end

  it "comprar, buscar, destruir e tomar o controle valem pontos" do
    assert_equal [ 1, -1, 2, -1, 0 ], [ "Draw 2 cards.", "Draw 1 card.", "Add 1 Warrior monster from your Deck to your hand.", "Destroy all monsters on the field.",
                                        "Take control of 1 monster your opponent controls." ].map { |text| of(spell(text)) }
  end

  it "o efeito do monstro soma no máximo um ponto, para não passar na frente do ataque" do
    assert_equal 1, of(monster(1000, text: "Add 1 monster from your Deck to your hand, then draw 2 cards. Destroy that monster."))
  end

  it "a magia que atrapalha o oponente de outro jeito fica no meio, e a que não faz nada disso fica por último" do
    assert_equal [ -2, -2, -2 ], [ "Return 1 monster to the hand.", "Destroy the face-up monster with the lowest ATK.", "Target 1 monster; it loses 800 ATK." ].map { |text| of(spell(text)) }
    assert_equal [ -6, -5 ], [ of(spell("A monster gains 500 ATK.")), of(spell("Gain 500 LP for each card.", type: "Trap")) ]
  end

  it "não atacar, se destruir, ir para o campo do oponente e só ganhar vida tiram pontos" do
    {
      "This card cannot attack." => -4, "This card cannot attack directly." => 2, "During the End Phase: Destroy this card." => -1,
      "If this card attacks, it is changed to Defense Position." => 0, "Special Summon this card to your opponent's field." => -4,
      "Remove 1 counter from this card. If you cannot, destroy it." => 0, "This card loses 500 ATK." => 0
    }.each { |text, points| assert_equal points, of(monster(1450, text:)), text }
    assert_equal(-3, of(spell("Gain 1000 LP, then draw 1 card.")))
  end

  it "o texto do monstro normal é só história" do
    assert_equal 4, of(monster(1900, text: "Draw 2 cards.", types: %w[Normal]))
  end
end
