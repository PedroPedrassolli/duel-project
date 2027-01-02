require "test_helper"

class Decks::KindTest < ActiveSupport::TestCase
  def traits(name, race: "Warrior", types: [], level: 4, **) = Decks::Traits.new(Card.new(name:, card_type: "Monster", monster_types: types, race:, level:, **), [])

  it "a raça da maioria das escolhidas é o tipo do deck, e sem maioria não há tipo nenhum" do
    warrior, dragon = traits("Guerreiro"), traits("Dragão", race: "Dragon")
    many, half = [ [ warrior ] * 3 + [ dragon ], [ warrior, dragon ] ].map { |seeds| Decks::Kind.new(seeds) }

    assert_equal [ true, false ], [ warrior, dragon ].map { |card| many.include?(card) }
    assert_equal [ false, false ], [ warrior, dragon ].map { |card| half.include?(card) }
  end

  it "o tipo de um deck de Xyz é quem serve de matéria para ele, de qualquer raça" do
    kind = Decks::Kind.new([ traits("Xyz", types: %w[Xyz], text: "2 Level 4 monsters") ])
    dragon, small, other = traits("Dragão", race: "Dragon"), traits("Pequeno", level: 3), traits("Outro Xyz", types: %w[Xyz], text: "2 Level 4 monsters")

    assert_equal [ true, false, false ], [ dragon, small, other ].map { |card| kind.include?(card) }
  end
end
