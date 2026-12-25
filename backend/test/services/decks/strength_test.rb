require "test_helper"

class Decks::StrengthTest < ActiveSupport::TestCase
  def traits(name, **card) = Decks::Traits.new(Card.new(name:, card_type: "Monster", monster_types: [], level: 4, **card), [])

  it "a carta medida usa a medida, e a nova a nota pelo texto" do
    name, points = Decks::Strength.measured.first

    assert_equal points, Decks::Strength.of(traits(name))
    assert_in_delta 1.6, Decks::Strength.of(traits("Carta nova", attack: 1900))
  end

  it "toda carta medida existe no jogo, com pontos que cabem na conta" do
    assert_empty Decks::Strength.measured.keys - PoolCards.pool.keys
    assert(Decks::Strength.measured.values.all? { |points| points.between?(-6, 6) })
  end

  it "toda carta coringa tem medida" do
    assert_empty Decks::Staples.points.keys - Decks::Strength.measured.keys
  end
end
