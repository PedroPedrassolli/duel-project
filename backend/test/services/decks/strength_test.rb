require "test_helper"

class Decks::StrengthTest < ActiveSupport::TestCase
  def traits(name, **card) = Decks::Traits.new(Card.new(name:, card_type: "Monster", monster_types: [], level: 4, **card), [])

  it "a carta medida usa a medida, e a nova a nota pelo texto" do
    name, points = Decks::Strength.measured.first

    assert_equal points, Decks::Strength.of(traits(name))
    assert_in_delta 1.6, Decks::Strength.of(traits("Carta nova", attack: 1900))
  end

  it "no deck de Pêndulo vale a medida feita com ele, e quem não tem essa usa a de sempre" do
    name, points = Decks::Strength.in_pendulum.first
    other = (Decks::Strength.measured.keys - Decks::Strength.in_pendulum.keys).first

    assert_equal points, Decks::Strength.of(traits(name), pendulum: true)
    assert_equal Decks::Strength.measured[other], Decks::Strength.of(traits(other), pendulum: true)
  end

  it "toda carta medida existe no jogo, com pontos que cabem na conta" do
    [ Decks::Strength.measured, Decks::Strength.in_pendulum ].each do |cards|
      assert_empty cards.keys - PoolCards.pool.keys
      assert(cards.values.all? { |points| points.between?(-6, 6) })
    end
  end

  it "toda carta coringa tem medida" do
    assert_empty Decks::Staples.points.keys - Decks::Strength.measured.keys
  end

  it "toda carta das épocas novas tem medida" do
    new_cards = GameData::Pool.new_cards(Rails.root.join("db/seeds/jogo")).pluck("nome")

    assert_empty new_cards - Decks::Strength.measured.keys
  end
end
