require "test_helper"

class Decks::ExtraPicksTest < ActiveSupport::TestCase
  def traits(name, types: %w[Effect], type: "Monster", codes: [], **card)
    Decks::Traits.new(Card.new(name:, card_type: type, monster_types: types, **card), codes)
  end

  def picks(main, copies = 3) = Decks::ExtraPicks.new(main.to_h { |traits| [ traits, copies ] })
  def possible?(target, *main) = picks(main).possible?(target)

  let(:polymerization) { traits("Polymerization", type: "Spell", types: [], text: "Fusion Summon 1 Fusion Monster from your Extra Deck, using monsters from your hand or field.") }
  let(:miracle) { traits("Fusão do Cemitério", type: "Spell", types: [], text: "Fusion Summon 1 Fusion Monster from your Extra Deck, by banishing Fusion Materials from your field or your GY.") }
  let(:tuner) { traits("Junk Synchron", types: %w[Tuner Effect], level: 3, race: "Warrior", card_attribute: "DARK") }

  it "a Fusão pede os materiais e a magia, menos a de contato" do
    avian, burst = traits("Avian"), traits("Burstinatrix")
    wingman = traits("Flame Wingman", types: %w[Fusion], text: "\"Avian\" + \"Burstinatrix\"")
    contact = traits("Aqua Neos", types: %w[Fusion], text: "\"Avian\" + \"Burstinatrix\"\n(You do not use \"Polymerization\".)")

    assert possible?(wingman, avian, burst, polymerization)
    refute possible?(wingman, avian, burst)
    refute possible?(wingman, avian, polymerization)
    assert possible?(contact, avian, burst)
  end

  it "a Fusão que pede atributos diferentes não sai com monstros de um atributo só" do
    knight = traits("Gilti-Gearfried", types: %w[Fusion], text: "2 Warrior monsters with different Attributes")
    light, dark = %w[LIGHT DARK].map { |attribute| traits("Guerreiro #{attribute}", race: "Warrior", card_attribute: attribute) }

    refute possible?(knight, light, polymerization)
    assert possible?(knight, light, dark, polymerization)
  end

  it "a Fusão que outra carta invoca pede essa carta" do
    koga = traits("Masked HERO Koga", types: %w[Fusion], text: "Must be Special Summoned with \"Mask Change\".")

    assert possible?(koga, traits("Mask Change", type: "Spell", types: []))
    refute possible?(koga, polymerization)
  end

  it "o Sincro pede níveis que somam, com um ou dois monstros além do Tuner" do
    junk = traits("Junk Warrior", types: %w[Synchro], level: 5, text: "1 Tuner + 1 or more non-Tuner monsters")
    stardust = traits("Stardust Dragon", types: %w[Synchro], level: 8, text: "1 Tuner + 1 or more non-Tuner monsters")
    two, three = traits("Dois", level: 2), traits("Três", level: 3)

    assert possible?(junk, tuner, two)
    refute possible?(junk, tuner, three)
    assert possible?(stardust, tuner, two, three)
    refute possible?(junk, two, three)
  end

  it "o Xyz pede monstros do mesmo nível, e da raça quando ele cita uma" do
    utopia = traits("Utopia", types: %w[Xyz], level: 4, text: "2 Level 4 monsters")
    warrior = traits("Heroic Champion", types: %w[Xyz], level: 4, text: "2 Level 4 Warrior monsters")
    ones = Array.new(2) { |number| traits("Quatro #{number}", level: 4, race: "Warrior") }

    assert possible?(utopia, *ones)
    refute possible?(utopia, traits("Três", level: 3))
    assert possible?(warrior, *ones)
    refute possible?(warrior, traits("Fera 1", level: 4, race: "Beast"), traits("Fera 2", level: 4, race: "Beast"))
  end

  it "só vai para o Extra Deck quem o deck invoca com frequência: mais cópias para quem pede mais materiais" do
    two, three = [ 2, 3 ].map { |amount| traits("Xyz de #{amount}", types: %w[Xyz], level: 4, text: "#{amount} Level 4 monsters") }
    fours = ->(amount) { Array.new(amount) { |number| traits("Quatro #{number}", level: 4) } }

    assert_equal([ false, true, true ], [ 1, 2, 3 ].map { |amount| picks(fours[amount]).likely?(two) })
    assert_equal([ false, true ], [ 2, 3 ].map { |amount| picks(fours[amount]).likely?(three) })
  end

  it "a Fusão confere quantidade, Gemini e a lista de quem tem que participar, e a de cinco monstros pede a magia que usa o cemitério" do
    raptinus = traits("Raptinus", types: %w[Fusion], text: "1 Gemini monster + 1 Gemini monster")
    divine = traits("Divine Neos", types: %w[Fusion], text: "Must be Fusion Summoned using any 5 \"Neos\", \"Neo-Spacian\", or \"HERO\" monsters, including at least 1 \"Neos\" monster and 1 \"Neo-Spacian\" monster.")
    gemini, hero, neos, mole = traits("Alius", types: %w[Gemini Effect]), traits("Elemental HERO Heat", codes: [ 0x3008 ]), traits("Elemental HERO Neos", codes: [ 0x3008, 0x9 ]), traits("Neo-Spacian Mole", codes: [ 0x1f ])

    assert possible?(raptinus, gemini, polymerization)
    refute picks([ gemini, polymerization ], 1).possible?(raptinus)
    refute possible?(raptinus, hero, polymerization)
    assert possible?(divine, hero, neos, mole, miracle)
    refute possible?(divine, hero, neos, miracle)
    refute possible?(divine, hero, neos, mole, polymerization)
  end

  it "o Sincro que pede dois ou mais não Reguladores não se contenta com um" do
    trishula = traits("Trishula", types: %w[Synchro], level: 9, text: "1 Tuner + 2+ non-Tuner monsters")

    refute possible?(trishula, tuner, traits("Seis", level: 6))
    assert possible?(trishula, tuner, traits("Quatro", level: 4), traits("Dois", level: 2))
    assert possible?(trishula, tuner, traits("Três", level: 3))
  end

  it "o Regulador e o outro material têm que ser do tipo que o Sincro pede" do
    trident = traits("Trident Dragion", types: %w[Synchro], level: 5, text: "1 Dragon Tuner + 1 or more non-Tuner Dragon monsters")
    dragon = traits("Dragão", level: 2, race: "Dragon")

    refute possible?(trident, tuner, dragon)
    assert possible?(trident, traits("Regulador Dragão", types: %w[Tuner], level: 3, race: "Dragon"), dragon)
  end

  it "o nível escrito por extenso também conta" do
    venom = traits("Greedy Venom", types: %w[Fusion], text: "1 \"Predaplant\" monster + 1 DARK monster whose original Level is 8 or higher")
    plant = traits("Predaplant Cobra", codes: [ 0x10f3 ], card_attribute: "DARK", level: 3)

    refute possible?(venom, plant, polymerization)
    assert possible?(venom, plant, traits("Oito", card_attribute: "DARK", level: 8), polymerization)
  end

  it "o que pede outro monstro do Extra Deck ou um atributo ausente fica de fora" do
    quasar = traits("Shooting Quasar", types: %w[Synchro], level: 12, text: "1 Synchro Tuner + 2 Synchro Monsters")
    electrum = traits("Electrum", types: %w[Fusion], text: "1 LIGHT monster + 1 DARK monster")

    refute possible?(quasar, tuner)
    refute possible?(electrum, tuner, polymerization)
  end
end
