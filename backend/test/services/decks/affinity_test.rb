require "test_helper"

class Decks::AffinityTest < ActiveSupport::TestCase
  let(:affinity) { Decks::Affinity.new(Decks::ReadyDecks.new([ [ "Sangan", "Kuriboh" ] ])) }

  def traits(name, families: [], type: "Monster", types: %w[Effect], race: name, card_attribute: name, **card)
    Decks::Traits.new(Card.new(name:, card_type: type, monster_types: types, race:, card_attribute:, **card), families)
  end

  def between(one, other) = affinity.between(one, other)

  it "o nome citado, a família e os decks prontos aproximam as cartas" do
    avian = traits("Avian", families: [ 0x3008 ])

    assert_equal 16, between(traits("Feather Shot", type: "Spell", types: [], text: "Select 1 \"Avian\" you control."), avian)
    assert_equal 6, between(avian, traits("Sparkman", families: [ 0x8 ]))
    assert_in_delta 10, between(traits("Sangan"), traits("Kuriboh"))
    assert affinity.linked?(avian, traits("Sparkman", families: [ 0x8 ]))
  end

  it "a raça e o atributo contam pouco, e mais quando a carta pede" do
    zombie = traits("Ryu Kokki", race: "Zombie", card_attribute: "DARK")

    assert_equal 3, between(zombie, traits("Pyramid Turtle", race: "Zombie", card_attribute: "DARK"))
    assert_equal 3, between(zombie, traits("Call of the Mummy", type: "Spell", types: [], text: "Special Summon 1 Zombie monster."))
    assert affinity.theme?(traits("Call of the Mummy", type: "Spell", types: [], text: "Special Summon 1 Zombie monster."), zombie)
  end

  it "o monstro do Extra Deck puxa o que o invoca" do
    fusion = traits("Flame Wingman", types: %w[Fusion Effect], text: "A + B")
    synchro = traits("Junk Warrior", types: %w[Synchro Effect], level: 5, text: "1 Tuner + 1 non-Tuner")
    xyz = traits("Utopia", types: %w[Xyz Effect], level: 4, text: "2 Level 4 monsters")

    assert_equal 10, between(fusion, traits("Polymerization", type: "Spell", types: [], text: "Fusion Summon 1 Fusion Monster."))
    assert_equal [ 6, 0 ], [ between(synchro, traits("Tuner", types: %w[Tuner], level: 3)), between(synchro, traits("Outro", level: 2)) ]
    assert_equal [ 6, 0 ], [ between(xyz, traits("Quatro", level: 4)), between(xyz, traits("Três", level: 3)) ]
  end

  it "a escala baixa combina com a alta" do
    low, high = [ 1, 8 ].map { |scale| traits("Escala #{scale}", types: %w[Pendulum], scale:) }

    assert_equal [ 6, 0 ], [ between(low, high), between(low, traits("Escala 2", types: %w[Pendulum], scale: 2)) ]
  end
end
