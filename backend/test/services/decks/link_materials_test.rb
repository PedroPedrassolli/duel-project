require "test_helper"

class Decks::LinkMaterialsTest < ActiveSupport::TestCase
  def monster(name = "Monstro", types: %w[Effect], codes: [], **card) = Decks::Traits.new(Card.new(name:, card_type: "Monster", monster_types: types, **card), codes)
  def link(text, number) = monster("Alvo", types: %w[Link Effect], link: number, text:)
  def asked(text, number) = link(text, number).parts.choices.map { |requests| requests.map { |request| [ request.amount, request.text ] } }
  def possible?(target, *main) = Decks::ExtraPicks.new(main.index_with(1)).possible?(target)

  it "pede tantos monstros quanto o número do Link, e não o mínimo do texto" do
    assert_equal [ [ [ 3, "2+ Effect Monsters" ] ] ], asked("2+ Effect Monsters\nGains 500 ATK.", 3)
    assert_equal [ [ [ 4, "2+ Effect Monsters" ] ] ], asked("2+ Effect Monsters\nGains 500 ATK.", 4)
  end

  it "o monstro que o texto manda incluir conta como um dos materiais" do
    assert_equal [ [ [ 1, "2 monsters" ], [ 1, "a \"Trickstar\" monster" ] ] ], asked("2 monsters, including a \"Trickstar\" monster", 2)
    assert_equal [ [ [ 2, "2+ monsters" ], [ 1, "a Spellcaster monster" ] ] ], asked("2+ monsters including a Spellcaster monster", 3)
  end

  it "só serve o monstro que o texto pede" do
    cyberse, warrior = monster("Gadget", race: "Cyberse", level: 4), monster("Guerreiro", race: "Warrior", level: 4)
    talker = link("2 Cyberse monsters", 2)

    assert possible?(talker, cyberse, monster("Outro", race: "Cyberse"))
    refute possible?(talker, cyberse, warrior)
    assert possible?(link("1 Level 4 or lower Cyberse monster", 1), cyberse)
    refute possible?(link("1 Level 4 or lower Cyberse monster", 1), monster("Grande", race: "Cyberse", level: 8), warrior)
  end

  it "o que o texto recusa fica de fora, seja tipo de carta ou atributo" do
    raye, kagari = monster("Sky Striker Ace - Raye", codes: [ 0x1115 ], card_attribute: "DARK"), monster("Sky Striker Ace - Fogo", codes: [ 0x1115 ], card_attribute: "FIRE")

    assert possible?(link("1 non-FIRE \"Sky Striker Ace\" monster", 1), raye)
    refute possible?(link("1 non-FIRE \"Sky Striker Ace\" monster", 1), kagari)
  end

  it "o Normal de Invocação-Normal não é o tipo da carta" do
    assert possible?(link("1 Normal Summoned monster with 1000 or less ATK", 1), monster("Fraco", attack: 800))
    refute possible?(link("1 Normal Summoned monster with 1000 or less ATK", 1), monster("Forte", attack: 1800))
  end

  it "materiais do mesmo tipo precisam ser iguais entre si, e os diferentes, diferentes" do
    dragon, other_dragon, fiend = monster("Um", race: "Dragon"), monster("Dois", race: "Dragon"), monster("Três", race: "Fiend")

    assert possible?(link("2 monsters with the same Type, except Tokens", 2), dragon, other_dragon)
    refute possible?(link("2 monsters with the same Type, except Tokens", 2), dragon, fiend)
    assert possible?(link("2 monsters with different Types", 2), dragon, fiend)
    refute possible?(link("2 monsters with different Types", 2), dragon, other_dragon)
    refute possible?(link("2+ monsters with different Types", 3), dragon, other_dragon, fiend)
    refute possible?(link("2 monsters with different Types and different Attributes", 2), monster("Um", race: "Dragon", card_attribute: "FIRE"), monster("Dois", race: "Fiend", card_attribute: "FIRE"))
  end

  it "o Link que gasta outro Link diz qual, e o que está fora do alcance não tem plano" do
    equimax = link("2+ Effect Monsters, including a Link Monster", 3)

    assert equimax.parts.helper.met_by?(link("2 monsters", 2))
    refute equimax.parts.helper.met_by?(monster)
    [ "2+ monsters Special Summoned from the Extra Deck", "3 monsters, including a Token", "2 Link Monsters", "2 monsters with the same Type and Attribute" ].each { |text| assert_empty asked(text, 3), text }
  end
end
