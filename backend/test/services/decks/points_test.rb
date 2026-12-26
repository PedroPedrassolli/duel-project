require "test_helper"

class Decks::PointsTest < ActiveSupport::TestCase
  Plan = Data.define(:shares, :center) do
    def follows(traits) = shares.fetch(traits.name, 0)
    def ours?(traits) = follows(traits) >= 1
    def central?(traits) = center.include?(traits.name)
  end

  def traits(name, type: "Monster", attack: 1500) = Decks::Traits.new(Card.new(name:, card_type: type, monster_types: [], attack:, level: 4), [])
  def points(traits, pendulum: false, center: [], **shares) = Decks::Points.new(Plan.new(shares.transform_keys(&:to_s), center), pendulum:).of(traits)

  it "a carta que cita a escolhida e a que ela pede ganham dois pontos, e a do mesmo tipo, menos de um" do
    monster, spell = traits("Desconhecida"), traits("Apoio", type: "Spell")

    assert_in_delta Decks::Strength.of(spell) + 2, points(spell, Apoio: 1.5)
    assert_in_delta Decks::Strength.of(monster) + 2, points(monster, Desconhecida: 0.7)
    assert_in_delta Decks::Strength.of(monster) + 0.15, points(monster, Desconhecida: 0.15)
    assert_in_delta Decks::Strength.of(monster), points(monster)
  end

  it "a carta da família fica com a força medida, porque quem conta a família é a forma do deck" do
    monster = traits("Desconhecida")

    assert_in_delta Decks::Strength.of(monster), points(monster, Desconhecida: 1)
  end

  it "a carta central do arquétipo vale um pouco mais que as outras da família" do
    monster = traits("Desconhecida")

    assert_in_delta Decks::Strength.of(monster) + 0.7, points(monster, center: [ "Desconhecida" ], Desconhecida: 1)
  end

  it "no deck de Pêndulo, o monstro do plano ganha mais pontos, e o de fora perde" do
    card = traits("Desconhecida")
    strength = Decks::Strength.of(card)

    assert_in_delta strength + 4, points(card, pendulum: true, Desconhecida: 1)
    assert_in_delta strength - 1.5, points(card, pendulum: true)
  end

  it "no deck de Pêndulo, a magia do plano pesa menos, porque a escala já ocupa o lugar dela" do
    card = traits("Apoio", type: "Spell")

    assert_in_delta Decks::Strength.of(card) + 0.5, points(card, pendulum: true, Apoio: 1)
  end

  it "no deck de Pêndulo, quem busca carta no deck vale mais do que o computador consegue medir" do
    seeker = Decks::Traits.new(Card.new(name: "Buscadora", card_type: "Monster", monster_types: %w[Effect], attack: 1500, level: 4, text: "When this card is Normal Summoned: You can add 1 \"Trupe\" monster from your Deck to your hand."), [])

    assert_in_delta Decks::Strength.of(seeker) + 4 + Decks::Points::SEARCHER, points(seeker, pendulum: true, Buscadora: 1)
  end

  it "no deck de Pêndulo, a magia coringa serve em qualquer plano, e o monstro forte de fora não" do
    dark_hole, cyber_dragon = traits("Dark Hole", type: "Spell"), traits("Cyber Dragon")

    assert_in_delta Decks::Strength.of(dark_hole, pendulum: true), points(dark_hole, pendulum: true)
    assert_in_delta Decks::Strength.of(cyber_dragon, pendulum: true) - 1.5, points(cyber_dragon, pendulum: true)
  end
end
