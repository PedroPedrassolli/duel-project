require "test_helper"

class Decks::NeedsTest < ActiveSupport::TestCase
  def traits(name, type: "Monster", types: %w[Effect], families: [], **card)
    Decks::Traits.new(Card.new(name:, card_type: type, monster_types: type == "Monster" ? types : [], **card), families)
  end

  def answers?(card, other, need) = Decks::Needs.answers?(need, card, other)

  let(:reinforcement) { traits("Reinforcement of the Army", type: "Spell", text: "Add 1 Level 4 or lower Warrior monster from your Deck to your hand.") }
  let(:farmgirl) { traits("Kozmo Farmgirl", families: [ 210 ], text: "Special Summon 1 \"Kozmo\" monster from your hand.") }
  let(:terraforming) { traits("Terraforming", type: "Spell", text: "Add 1 Field Spell from your Deck to your hand.") }

  it "diz o que cada carta pede das outras" do
    assert_equal [ [ :targets ], [ :company ], [ :kind ], [] ], [ reinforcement, farmgirl, terraforming, traits("Dark Hole", type: "Spell", text: "Destroy all monsters.") ].map { |card| Decks::Needs.of(card) }
  end

  it "sabe quem atende cada pedido" do
    warrior, dragon = traits("Guerreiro", race: "Warrior", level: 4), traits("Dragão", race: "Dragon", level: 4)

    assert_equal([ true, false ], [ warrior, dragon ].map { |other| answers?(reinforcement, other, :targets) })
    assert_equal([ true, true, false ], [ traits("Kozmo Sliprider"), traits("Outra", families: [ 210 ]), warrior ].map { |other| answers?(farmgirl, other, :company) })
    assert_equal([ true, false ], [ traits("Umi", type: "Spell", property: "Field"), warrior ].map { |other| answers?(terraforming, other, :kind) })
  end

  it "a carta perde menos pontos quanto mais fácil é achar o que ela pede" do
    losses = [ 0, 3, 9, 40 ].map { |copies| Decks::Needs.missing(farmgirl, copies) }

    assert_equal losses.sort.reverse, losses
    assert_equal [ Decks::Needs::LOSS["Monster"], 0 ], [ losses.first, losses.last ]
  end

  it "quem busca no deck só precisa de três alvos, e magia sem alvo não serve para nada" do
    assert_equal [ Decks::Needs::LOSS["Spell"], 0, 0 ], [ 0, 3, 12 ].map { |copies| Decks::Needs.missing(reinforcement, copies) }
  end
end
