require "test_helper"

class Decks::PartnersTest < ActiveSupport::TestCase
  Stand = Data.define(:points_of) do
    def of(traits) = points_of.fetch(traits.name) { traits.quality }
  end

  def traits(name, type: "Monster", types: %w[Effect], codes: [], **card)
    Decks::Traits.new(Card.new(name:, card_type: type, monster_types: type == "Monster" ? types : [], attack: 1000, **card), codes)
  end

  def spell(name, text, **card) = traits(name, type: "Spell", text:, **card)
  def partners(seed, *others, points: {}) = Decks::Partners.new([ seed ], others, Decks::ReadyDecks.new([ [ "Polymerization" ] ]), Stand.new(points))
  def names(cards) = cards.map(&:name)

  it "a Fusão leva a quantidade certa de cada material, os melhores primeiro" do
    dragon = traits("Panzer Dragon", types: %w[Fusion], text: "1 Machine monster + 2 Dragon monsters")
    machines = [ 1500, 2100 ].map { |attack| traits("Máquina #{attack}", race: "Machine", level: 4, attack:) }
    dragons = [ 1200, 1900, 1700 ].map { |attack| traits("Dragão #{attack}", race: "Dragon", level: 4, attack:) }

    assert_equal [ "Máquina 2100", "Dragão 1900", "Dragão 1700" ], names(partners(dragon, *machines, *dragons).to_a)
  end

  it "o Ritual e a magia dele se acham pelo nome ou pelo que a magia pede" do
    gishki = traits("Evigishki Gustkraken", types: %w[Ritual], codes: [ 0x3a ], card_attribute: "WATER", level: 6, text: "You can Ritual Summon this card with any \"Gishki\" Ritual Spell.")
    mirror = spell("Gishki Aquamirror", "This card can be used to Ritual Summon any \"Gishki\" Ritual Monster.", property: "Ritual", codes: [ 0x3a ])
    chant = spell("Earth Chant", "This card can be used to Ritual Summon any EARTH Ritual Monster.", property: "Ritual")

    assert_equal [ "Gishki Aquamirror" ], names(partners(gishki, mirror, chant).to_a)
    assert_equal [ "Evigishki Gustkraken" ], names(partners(mirror, gishki, chant).to_a)
  end

  it "quem só entra por uma carta leva essa carta e o que ela pede" do
    kuriboh = traits("Winged Kuriboh LV10", text: "Cannot be Normal Summoned/Set. Must be Special Summoned with \"Transcendent Wings\".")
    wings = spell("Transcendent Wings", "Send 1 \"Winged Kuriboh\" you control to the GY; Special Summon 1 \"Winged Kuriboh LV10\".")
    cards = [ kuriboh, traits("Winged Kuriboh"), traits("Winged Kuriboh LV9"), wings ]

    assert_equal [ "Transcendent Wings", "Winged Kuriboh" ], names(partners(kuriboh, *cards).to_a)
  end

  it "o Sincro leva um Regulador e um monstro cujos níveis somam o dele" do
    synchro = traits("Junk Warrior", types: %w[Synchro], level: 5, text: "1 Tuner + 1 or more non-Tuner monsters")
    tuners = [ 1, 3 ].map { |level| traits("Regulador #{level}", types: %w[Tuner], level:) }
    others = [ 2, 3 ].map { |level| traits("Outro #{level}", level:) }

    assert_equal [ "Regulador 3", "Outro 2" ], names(partners(synchro, *tuners, *others).to_a)
    assert_empty partners(synchro, *tuners).to_a
  end

  it "o Xyz leva monstros do nível e do tipo que ele pede" do
    xyz = traits("Heroic Champion", types: %w[Xyz], level: 4, text: "2 Level 4 Warrior monsters")
    fits = Array.new(4) { |number| traits("Guerreiro #{number}", race: "Warrior", level: 4) }

    assert_equal [ "Guerreiro 0", "Guerreiro 1", "Guerreiro 2" ], names(partners(xyz, traits("Fera", race: "Beast", level: 4), *fits).to_a)
  end

  it "o Pêndulo leva a melhor carta da outra escala" do
    low = traits("Escala 1", types: %w[Pendulum], scale: 1)
    others = [ 2, 8, 5 ].map { |scale| traits("Escala #{scale}", types: %w[Pendulum], scale:) }

    assert_equal [ "Escala 8" ], names(partners(low, *others, points: { "Escala 8" => 5 }).to_a)
  end

  it "a magia de Fusão tem que invocar a Fusão do deck, e a do próprio tema vem antes" do
    fusion = traits("Gem-Knight Ruby", types: %w[Fusion], codes: [ 0x1047 ], race: "Pyro", text: "A + B")
    polymerization = spell("Polymerization", "Fusion Summon 1 Fusion Monster from your Extra Deck, using monsters from your hand or field.", property: "Normal")
    own = spell("Gem-Knight Fusion", "Fusion Summon 1 \"Gem-Knight\" Fusion Monster from your Extra Deck, using monsters from your hand or field.", property: "Normal")
    dark = spell("Dark Fusion", "Fusion Summon 1 Fiend Fusion Monster from your Extra Deck, using monsters from your hand or field.", property: "Normal")
    field = spell("D-Fusion", "Fusion Summon 1 Fusion Monster from your Extra Deck, using monsters you control as Fusion Material.", property: "Normal")

    assert_equal [ "Gem-Knight Fusion", "Polymerization" ], names(partners(fusion, polymerization, dark, field, own).fusion_spells([ fusion ]))
  end

  it "o Link leva um monstro para cada número dele, os melhores primeiro" do
    talker = traits("Decode Talker", types: %w[Link Effect], link: 3, text: "2+ Effect Monsters")
    honeybot = traits("Honeybot", types: %w[Link], link: 2, text: "2 Cyberse monsters")
    cyberses = [ 1000, 1800, 1500 ].map { |attack| traits("Ciberso #{attack}", race: "Cyberse", level: 4, attack:) }
    warrior = traits("Guerreiro", race: "Warrior", level: 4, attack: 2000)

    assert_equal [ "Ciberso 1800", "Ciberso 1500" ], names(partners(honeybot, warrior, *cyberses).to_a)
    assert_equal [ "Guerreiro", "Ciberso 1800", "Ciberso 1500" ], names(partners(talker, warrior, *cyberses).to_a)
  end
end
