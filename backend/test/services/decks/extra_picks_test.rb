require "test_helper"

class Decks::ExtraPicksTest < ActiveSupport::TestCase
  def traits(name, types: %w[Effect], type: "Monster", **card)
    Decks::Traits.new(Card.new(name:, card_type: type, monster_types: types, **card), [])
  end

  def possible?(target, *main) = Decks::ExtraPicks.new(main.to_h { |traits| [ traits, 3 ] }).possible?(target)

  let(:polymerization) { traits("Polymerization", type: "Spell", types: [], text: "Fusion Summon 1 Fusion Monster.") }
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

  it "o Sincro pede níveis que somam, com um ou dois monstros além do Tuner" do
    junk = traits("Junk Warrior", types: %w[Synchro], level: 5, text: "1 Tuner + 1 or more non-Tuner monsters")
    stardust = traits("Stardust Dragon", types: %w[Synchro], level: 8, text: "1 Tuner + 1 or more non-Tuner monsters")
    two, three = traits("Dois", level: 2), traits("Três", level: 3)

    assert possible?(junk, tuner, two)
    refute possible?(junk, tuner, three)
    assert possible?(stardust, tuner, two, three)
    refute possible?(junk, two, three)
  end

  it "o Xyz pede pelo menos quatro cartas do mesmo nível, e da raça quando ele cita uma" do
    utopia = traits("Utopia", types: %w[Xyz], level: 4, text: "2 Level 4 monsters")
    warrior = traits("Heroic Champion", types: %w[Xyz], level: 4, text: "2 Level 4 Warrior monsters")
    ones = Array.new(2) { |number| traits("Quatro #{number}", level: 4, race: "Warrior") }

    assert possible?(utopia, *ones)
    refute possible?(utopia, ones.first)
    assert possible?(warrior, *ones)
    refute possible?(warrior, traits("Fera 1", level: 4, race: "Beast"), traits("Fera 2", level: 4, race: "Beast"))
  end

  it "o que pede outro monstro do Extra Deck ou um atributo ausente fica de fora" do
    quasar = traits("Shooting Quasar", types: %w[Synchro], level: 12, text: "1 Synchro Tuner + 2 Synchro Monsters")
    electrum = traits("Electrum", types: %w[Fusion], text: "1 LIGHT monster + 1 DARK monster")

    refute possible?(quasar, tuner)
    refute possible?(electrum, tuner, polymerization)
  end
end
