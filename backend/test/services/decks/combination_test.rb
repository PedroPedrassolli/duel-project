require "test_helper"

class Decks::CombinationTest < ActiveSupport::TestCase
  def traits(name, type: "Monster", text: nil, **card)
    Decks::Traits.new(Card.new(name:, card_type: type, monster_types: type == "Monster" ? %w[Effect] : [], text:, **card), [])
  end

  let(:warrior) { traits("Guerreiro", race: "Warrior", level: 4) }
  let(:dragon) { traits("Dragão", race: "Dragon", level: 4) }
  let(:army) { traits("Reinforcement of the Army", type: "Spell", text: "Add 1 Level 4 or lower Warrior monster from your Deck to your hand.") }
  let(:combination) { Decks::Combination.new({ warrior => 1, dragon => 2, army => 3 }) }

  it "sozinha, a carta mais forte ganha" do
    assert_equal dragon, combination.best([ warrior, dragon ], worth: 0)
  end

  it "com uma carta no deck que precisa da outra, ganha a que combina com ela" do
    combination.add(army, 3)

    assert_equal warrior, combination.best([ warrior, dragon ], worth: 0)
  end

  it "a força do deck conta o que as cartas fazem juntas" do
    combination.add(army, 3)
    alone = combination.total
    combination.add(warrior, 3)

    assert_equal [ -3, 12 ], [ alone, combination.total ]
  end

  it "tirar a carta desfaz o que ela trouxe" do
    combination.add(army, 3)
    combination.add(warrior, 3)
    combination.add(warrior, -3)

    assert_equal [ { army => 3 }, -3 ], [ combination.deck, combination.total ]
  end

  it "não indica carta que vale menos que o mínimo" do
    assert_nil combination.best([ army ], worth: 0)
    assert_equal army, combination.best([ army ], worth: -5)
    assert_nil combination.best([], worth: 0)
  end
end
