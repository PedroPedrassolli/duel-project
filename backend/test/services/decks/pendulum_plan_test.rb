require "test_helper"

class Decks::PendulumPlanTest < ActiveSupport::TestCase
  Same = Data.define(:values) do
    def of(traits) = values.fetch(traits.name, 0)
  end

  def traits(name, level: 4, **card) = Decks::Traits.new(Card.new(name:, card_type: "Monster", monster_types: %w[Pendulum Effect], level:, **card), [])
  def scale(number, name = "Escala #{number}", **) = traits(name, scale: number, **)
  def body(level, name = "Corpo #{level}") = traits(name, level:)

  def plan(*cards, strong: {}, copies: 3, **)
    Decks::PendulumPlan.new(cards.select(&:scale), finders: cards, stock: cards.index_with(copies), points: Same.new(strong), **)
  end

  let(:low) { scale(1) }
  let(:high) { scale(8) }

  it "a chance cresce com escala baixa, escala alta e monstros que cabem entre as duas" do
    plan = plan(low, high, body(4), body(8))
    gains = [ low, high, body(4), body(8) ].map { |card| plan.tap { |full| [ low, high ].each { |scale| full.add(scale, 3) } }.gain(card) }

    assert(gains.first(3).all?(&:positive?))
    assert_equal 0, gains.last
  end

  it "sem uma das pontas, ou sem espaço entre elas, não há plano" do
    refute plan(scale(1), scale(2), scale(3)).possible?
    refute plan(scale(4), scale(5)).possible?
    assert plan(scale(1), scale(8)).possible?
  end

  it "tirar a carta desfaz o que ela trouxe" do
    plan = plan(low, high, body(4))
    before = plan.chance
    plan.add(low, 3)
    plan.add(low, -3)

    assert_equal before, plan.chance
  end

  it "a carta que busca uma escala vale mais que o corpo do mesmo nível" do
    seeker = traits("Buscadora", text: "When this card is Normal Summoned: You can add 1 \"Escala 8\" from your Deck to your hand.")
    plan = plan(low, high, body(4), seeker)
    [ low, high ].each { |scale| plan.add(scale, 3) }

    assert_operator plan.gain(seeker), :>, plan.gain(body(4))
  end

  it "a escala que só deixa invocar uma família não conta o monstro de fora" do
    joker = scale(8, "Trupe Alta", pendulum_text: "You cannot Pendulum Summon monsters, except \"Trupe\" monsters.")
    plan = plan(scale(1, "Trupe Baixa"), joker, body(4, "Trupe Atriz"), body(4, "Estranho"))
    plan.add(joker, 3)
    plan.add(scale(1, "Trupe Baixa"), 3)

    assert_operator plan.gain(body(4, "Trupe Atriz")), :>, 0
  end

  it "começa pelas escalas mais fortes, sete cópias de cada ponta" do
    lows, highs = [ 1, 2, 3, 4 ].map { |number| scale(number) }, [ 5, 6, 7, 8 ].map { |number| scale(number) }
    plan = plan(*lows, *highs, body(4), strong: { "Escala 1" => 3, "Escala 2" => 2, "Escala 3" => 1, "Escala 8" => 3, "Escala 7" => 2, "Escala 6" => 1 })
    core = plan.core.transform_keys(&:name)

    assert_equal [ 7, 7 ], [ lows, highs ].map { |scales| scales.sum { |card| core.fetch(card.name, 0) } }
  end

  it "só dá para montar em volta do Pêndulo com seis cópias de cada ponta e dez monstros que caibam" do
    bodies = Array.new(4) { |number| body(4, "Corpo #{number}") }

    refute plan(low, high, *bodies).enough?
    assert plan(low, scale(2), high, scale(7), *bodies).enough?
    assert_operator plan(low, scale(2), high, scale(7), *bodies).worth, :>, plan(low, high, *bodies).worth
  end

  it "escalas sem família só viram o plano do deck quando a coleção repete as melhores" do
    scales = [ 1, 2, 3, 4, 5, 6, 7, 8 ].map { |number| scale(number) }
    bodies = Array.new(10) { |number| body(4, "Corpo #{number}") }

    assert_equal([ true, false ], [ 3, 1 ].map { |copies| plan(*scales, *bodies, *scales.map { |card| scale(card.card.scale, "Outra #{card.name}") }, copies:, repeats: 2).enough? })
  end
end
