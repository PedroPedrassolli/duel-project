require "test_helper"

class Decks::CombinationTest < ActiveSupport::TestCase
  def traits(name, type: "Monster", text: nil, **card)
    Decks::Traits.new(Card.new(name:, card_type: type, monster_types: type == "Monster" ? %w[Effect] : [], text:, **card), [])
  end

  let(:warrior) { traits("Guerreiro", race: "Warrior", level: 4) }
  let(:dragon) { traits("Dragão", race: "Dragon", level: 4) }
  let(:army) { traits("Reinforcement of the Army", type: "Spell", text: "Add 1 Level 4 or lower Warrior monster from your Deck to your hand.") }
  let(:combination) { Decks::Combination.new({ warrior => 1, dragon => 2, army => 3 }) }

  def best(cards, worth) = combination.best(cards, worth:).first&.first

  it "sozinha, a carta mais forte ganha" do
    assert_equal dragon, best([ warrior, dragon ], 0)
  end

  it "com uma carta no deck que precisa da outra, ganha a que combina com ela" do
    combination.add(army, 3)

    assert_equal warrior, best([ warrior, dragon ], 0)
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

  it "diz também quanto vale a segunda melhor" do
    assert_equal [ [ dragon, 2 ], [ warrior, 1 ] ], combination.best([ warrior, dragon ], worth: 0)
  end

  it "não indica carta que vale menos que o mínimo" do
    assert_nil best([ army ], 0)
    assert_equal army, best([ army ], -5)
    assert_nil best([], 0)
  end

  it "a magia de Fusão só conta com a Fusão que precisa dela, e não com a de contato" do
    text = "Fusion Summon 1 Fusion Monster from your Extra Deck, using monsters from your hand or field."
    polymerization = traits("Polymerization", type: "Spell", text:)
    contact, normal = [ "\n(You do not use \"Polymerization\".)", "" ].map do |ending|
      Decks::Traits.new(Card.new(name: "Fusão#{ending.size}", card_type: "Monster", monster_types: %w[Fusion], text: "1 Warrior monster + 1 Dragon monster#{ending}"), [])
    end
    chances = [ contact, normal ].map do |fusion|
      Decks::Combination.new({ warrior => 1, dragon => 1, polymerization => 1 }, extras: { fusion => 1 }).tap { |deck| [ warrior, dragon, polymerization ].each { |card| deck.add(card, 3) } }.chance(polymerization)
    end

    assert_equal [ 0, 0.8 ], chances.map { |chance| chance.round(1) }
  end

  it "a carta escolhida pede o que precisa com mais força que as outras" do
    sworn = traits("Jurado", text: "Cannot be Normal Summoned/Set. Must be Special Summoned (from your hand) by Tributing 1 \"Dragão\".")
    gains = [ [ sworn ], [] ].map do |seeds|
      deck = Decks::Combination.new([ sworn, dragon ].index_with(1), seeds:)
      deck.add(sworn, 3)
      deck.gains([ dragon ])[dragon] - 1
    end

    assert_in_delta Decks::Combination::CHOSEN, gains.first / gains.last
  end

  it "o monstro do Extra Deck que a escolhida pede já está garantido, e não pesa contra ela" do
    base = Decks::Traits.new(Card.new(name: "Base", card_type: "Monster", monster_types: %w[Synchro], text: "1 Tuner + 1 or more non-Tuner monsters"), [])
    malefic = traits("Maléfico", text: "Cannot be Normal Summoned/Set. Must be Special Summoned (from your hand) by banishing 1 \"Base\" from your Extra Deck.")
    chances = [ [], [ base ] ].map { |bases| Decks::Combination.new({ malefic => 1 }, seeds: [ malefic ], bases:).chance(malefic) }

    assert_equal [ 0, 1 ], chances
  end

  it "quem outra carta do deck pede pelo nome tem para que servir; quem só é da família dela, não" do
    sage = traits("Sábio", text: "You can add 1 \"Guerreiro\" from your Deck to your hand.")
    family = traits("Chefe", text: "You can add 1 \"Dragão\" monster from your Deck to your hand.")
    deck = Decks::Combination.new([ warrior, dragon, sage, family ].index_with(1)).tap { |combination| [ sage, family ].each { |card| combination.add(card, 3) } }

    assert_equal [ true, false ], [ warrior, dragon ].map { |card| deck.named?(card) }
    assert_equal [ true, false ], [ warrior, dragon ].map { |card| deck.wanted?(card) }
  end

  it "o material que uma Fusão do deck pede pelo nome tem para que servir, desde que ela dê para fazer" do
    fusion = Decks::Traits.new(Card.new(name: "Fusão", card_type: "Monster", monster_types: %w[Fusion], text: "\"Dragão\" monster + 1 Warrior monster\n(You do not use \"Polymerization\".)"), [])
    deck = Decks::Combination.new([ warrior, dragon ].index_with(1), extras: { fusion => 1 })
    deck.add(dragon, 3)
    before = deck.wanted?(dragon)
    deck.add(warrior, 3)

    assert_equal [ false, true ], [ before, deck.wanted?(dragon) ]
  end
end
