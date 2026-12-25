require "test_helper"

class Decks::TraitsTest < ActiveSupport::TestCase
  include PoolCards

  def traits(name)
    add_cards([ name ])
    Decks::Traits.of([ Card.find_by!(name:) ]).sole
  end

  it "lê as famílias da engine e os nomes que o texto cita, sem contar o próprio nome nem ficha" do
    assert traits("Elemental HERO Sparkman").families.intersect?(traits("Elemental HERO Clayman").families)
    assert_equal [ "Polymerization" ], traits("Fusion Sage").quoted
    assert_empty traits("Scapegoat").quoted
    assert_empty traits("Axe of Despair").quoted
  end

  it "entende que raça e atributo a carta ajuda, sem contar os que ela atrapalha nem a lista que serve para quase tudo" do
    assert_equal [ "Spellcaster", "Fiend" ].sort, traits("Yami").races.sort
    assert_equal [ "LIGHT" ], traits("Luminous Spark").attributes
    assert_empty traits("Elemental Burst").attributes
    assert traits("Sogen").wants?(traits("Gearfried the Iron Knight"))
    refute traits("Sogen").wants?(traits("Reinforcement of the Army"))
  end

  it "separa o Extra Deck e os materiais que ele cita" do
    flame = traits("Elemental HERO Flame Wingman")

    assert_equal [ "extra", "main" ], [ flame.section, traits("Polymerization").section ]
    assert_equal [ "Elemental HERO Avian", "Elemental HERO Burstinatrix" ], flame.needed
    assert flame.needs_fusion_spell?
    assert traits("Polymerization").fusion_spell?
    refute traits("Elemental HERO Neos").needs_fusion_spell?
  end

  it "a magia de Fusão só serve para a Fusão que ela descreve" do
    flame = traits("Elemental HERO Flame Wingman")

    assert_equal [ true, true, false ], [ "Polymerization", "Vision Fusion", "Gem-Knight Fusion" ].map { |name| traits(name).fuses?(flame) }
    refute traits("Dark Calling").fusion_spell?
  end

  it "a Fusão de contato e a que uma carta invoca não usam magia de Fusão" do
    koga = traits("Masked HERO Koga")

    assert_equal [ false, "Mask Change" ], [ koga.needs_fusion_spell?, koga.summoned_by ]
    assert_equal [ false, false ], [ "Gladiator Beast Essedarii", "Gladiator Beast Gyzarus" ].map { |name| traits(name).needs_fusion_spell? }
  end

  it "junta o monstro de Ritual com a magia dele" do
    soldier, ritual = traits("Black Luster Soldier"), traits("Black Luster Ritual")

    assert soldier.partner?(ritual)
    assert ritual.partner?(soldier)
    refute ritual.partner?(traits("Relinquished"))
    assert traits("Earth Chant").partner?(soldier)
    refute traits("Earth Chant").partner?(traits("Relinquished"))
  end

  it "sabe quem ela ajuda a invocar e se busca no deck" do
    army, trade = traits("Reinforcement of the Army"), traits("Trade-In")

    assert_equal [ true, false ], [ "Gearfried the Iron Knight", "Dark Magician" ].map { |name| army.wants?(traits(name)) }
    assert_equal [ true, false ], [ "Dark Magician Girl", "Blue-Eyes White Dragon" ].map { |name| !trade.wants?(traits(name)) }
    assert_equal [ true, false ], [ army, trade ].map(&:from_deck)
    assert traits("Kozmo Farmgirl").summons?(traits("Kozmo Sliprider"))
    refute traits("Kozmo Farmgirl").summons?(traits("Dark Magician"))
  end

  it "a carta que não pede nada não combina com todo mundo, e a ficha não conta como pedido" do
    refute traits("Ancient Elf").wants?(traits("Dark Magician"))
    refute traits("Scapegoat").wants?(traits("Key Mouse"))
  end

  it "separa a mesma família da família parente, e sabe quem cita quem" do
    neos, burst, disk = traits("Elemental HERO Neos Alius"), traits("Elemental HERO Burstinatrix"), traits("Destiny HERO - Disk Commander")

    assert_equal [ true, false ], [ burst, disk ].map { |other| neos.same_family?(other) }
    assert_equal [ true, true ], [ burst, disk ].map { |other| neos.related?(other) }
    assert traits("Black Whirlwind").cites?(traits("Blackwing - Gale the Whirlwind"))
    assert traits("Blackwing - Gale the Whirlwind").cites?(traits("Black Whirlwind"))
  end

  it "a escala baixa combina com a alta" do
    low, high = traits("Stargazer Magician"), traits("Timegazer Magician")

    assert low.other_scale?(high)
    refute low.other_scale?(low)
  end

  it "sabe qual carta impede a outra de entrar em campo" do
    hunter, kristya = traits("Numeral Hunter"), traits("Archlord Kristya")

    assert_equal([ true, false, false ], [ "Number 39: Utopia", "Junk Warrior", "Dark Magician" ].map { |name| hunter.forbids?(traits(name)) })
    assert_equal([ true, false ], [ "Junk Warrior", "Dark Magician" ].map { |name| kristya.forbids?(traits(name)) })
    refute traits("Thunder Sea Horse").forbids?(traits("Junk Warrior"))
  end

  it "sabe quais cartas vencem o duelo juntas" do
    exodia = traits("Exodia the Forbidden One")

    assert exodia.wins_with?(traits("Left Arm of the Forbidden One"))
    refute exodia.wins_with?(traits("Sangan"))
    refute traits("Final Countdown").wins_with?(exodia)
  end

  it "só o monstro que não pode ser invocado normalmente depende de todas as cartas que cita" do
    metalzoa, zoa, metalmorph = traits("Metalzoa"), traits("Zoa"), traits("Metalmorph")

    assert metalzoa.missing?([ metalmorph ])
    refute metalzoa.missing?([ metalmorph, zoa ])
    refute traits("Mystic Swordsman LV2").missing?([])
    assert_empty traits("Mystic Swordsman LV2").needed
  end

  it "sabe quando a carta fica parada na mão com as outras que há no deck" do
    ritual, mirror, warrior = traits("Evigishki Mind Augus"), traits("Gishki Aquamirror"), traits("Gemini Elf")
    kuriboh, wings = traits("Winged Kuriboh LV10"), traits("Transcendent Wings")
    knives, magician = traits("Thousand Knives"), traits("Dark Magician")

    [ [ mirror, ritual ], [ ritual, mirror ], [ kuriboh, wings ], [ knives, magician ] ].each do |card, needed|
      assert card.stuck?([ warrior ])
      refute card.stuck?([ warrior, needed ])
    end
    [ warrior, traits("Dark Hole") ].each { |card| refute card.stuck?([]) }
  end
end
