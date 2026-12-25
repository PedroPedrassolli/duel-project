require "test_helper"

class Decks::PointsTest < ActiveSupport::TestCase
  Plan = Data.define(:shares) do
    def follows(traits) = shares.fetch(traits.name, 0)
  end

  def traits(name, type: "Monster", attack: 1500) = Decks::Traits.new(Card.new(name:, card_type: type, monster_types: [], attack:, level: 4), [])
  def points(traits, **shares) = Decks::Points.new(Plan.new(shares.transform_keys(&:to_s))).of(traits)

  it "a carta do plano ganha pontos, e a de fora perde" do
    card = traits("Desconhecida")
    strength = Decks::Strength.of(card)

    assert_in_delta strength + 4, points(card, Desconhecida: 1)
    assert_in_delta strength + 2, points(card, Desconhecida: 0.5)
    assert_in_delta strength - 1.5, points(card)
  end

  it "a magia e a armadilha do plano ganham menos que o monstro" do
    %w[Spell Trap].each do |type|
      card = traits("Apoio", type:)

      assert_in_delta Decks::Strength.of(card) + 1.5, points(card, Apoio: 1)
    end
  end

  it "a magia coringa serve em qualquer plano, e o monstro forte de fora não" do
    dark_hole, cyber_dragon = traits("Dark Hole", type: "Spell"), traits("Cyber Dragon")

    assert_in_delta Decks::Strength.of(dark_hole), points(dark_hole)
    assert_in_delta Decks::Strength.of(cyber_dragon) - 1.5, points(cyber_dragon)
  end
end
