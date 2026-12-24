require "test_helper"

class Decks::NeedsTest < ActiveSupport::TestCase
  def traits(name, type: "Monster", types: %w[Effect], families: [], **card)
    Decks::Traits.new(Card.new(name:, card_type: type, monster_types: type == "Monster" ? types : [], **card), families)
  end

  def met?(card, **others) = Decks::Needs.new(others.fetch(:deck)).met?(card)

  let(:warriors) { Array.new(3) { |number| traits("Guerreiro #{number}", race: "Warrior", level: 4) } }
  let(:reinforcement) { traits("Reinforcement of the Army", type: "Spell", text: "Add 1 Level 4 or lower Warrior monster from your Deck to your hand.") }

  it "a magia que busca precisa de alvos no deck" do
    assert met?(reinforcement, deck: warriors.first(1).index_with(3))
    refute met?(reinforcement, deck: warriors.first(1).index_with(2))
    refute met?(reinforcement, deck: { traits("Dragão", race: "Dragon", level: 4) => 3 })
  end

  it "a que descarta precisa de mais, porque a carta tem que estar na mão" do
    trade = traits("Trade-In", type: "Spell", text: "Discard 1 Level 8 monster; draw 2 cards.")
    big = Array.new(2) { |number| traits("Grande #{number}", level: 8) }

    assert met?(trade, deck: big.index_with(3))
    refute met?(trade, deck: big.first(1).index_with(3))
  end

  it "a carta que cita outra precisa dela, ou de alguém da mesma família" do
    farmgirl = traits("Kozmo Farmgirl", families: [ 210 ], text: "Special Summon 1 \"Kozmo\" monster from your hand.")

    refute met?(farmgirl, deck: warriors.index_with(3))
    assert met?(farmgirl, deck: { traits("Kozmo Sliprider") => 1 })
    assert met?(farmgirl, deck: { traits("Outra", families: [ 210 ]) => 1 })
  end

  it "a que pede um tipo de carta precisa de uma" do
    terraforming = traits("Terraforming", type: "Spell", text: "Add 1 Field Spell from your Deck to your hand.")

    refute met?(terraforming, deck: warriors.index_with(3))
    assert met?(terraforming, deck: { traits("Umi", type: "Spell", property: "Field") => 1 })
  end
end
