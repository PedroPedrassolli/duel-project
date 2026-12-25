require "test_helper"

class Decks::ExtraPlanTest < ActiveSupport::TestCase
  Stand = Data.define(:candidates, :close, :strong) do
    def follows(traits) = close.fetch(traits.name, 0)
    def family?(traits) = follows(traits) >= 1
    def enough? = close.any?
    def of(traits) = strong.fetch(traits.name, 0)
  end

  def traits(name, types: %w[Effect], **card) = Decks::Traits.new(Card.new(name:, card_type: "Monster", monster_types: types, **card), [])
  def xyz(name, rank, text = "2 Level #{rank} monsters") = traits(name, types: %w[Xyz], level: rank, text:)

  def plan(*extra, seeds: [], close: {}, strong: {})
    stand = Stand.new([ *monsters, *extra ], close, strong)
    Decks::ExtraPlan.new(seeds, monsters.index_with(3), stand, stand)
  end

  let(:monsters) { [ 2, 3, 4, 5, 6 ].map { |level| traits("Nível #{level}", level:) } }

  it "só puxa o deck para as melhores invocações, a mais forte de cada tipo" do
    strong = { "A" => 1, "B" => 5, "C" => 4, "D" => 3, "E" => 2, "Fraco" => 1 }
    cards = { "A" => 2, "B" => 3, "C" => 4, "D" => 5, "E" => 6, "Fraco" => 3 }.map { |name, rank| xyz(name, rank) }

    assert_equal %w[B C D E], plan(*cards, strong:).worth.select { |_traits, worth| worth.positive? }.keys.map(&:name).sort
  end

  it "a escolhida e as do mesmo tema puxam sempre, e as do tema valem mais" do
    cards = { "A" => 2, "B" => 3, "C" => 4, "D" => 5, "E" => 6 }.map { |name, rank| xyz(name, rank) }
    worth = plan(*cards, close: { "A" => 1 }, strong: { "B" => 5, "C" => 4, "D" => 3, "E" => 2 }).worth.transform_keys(&:name)
    seed = plan(*cards, seeds: [ cards.first ], strong: { "B" => 5, "C" => 4, "D" => 3, "E" => 2 }).worth.transform_keys(&:name)

    assert_operator worth["A"], :>, worth["B"]
    assert_operator seed["A"], :>, 0
  end

  it "não planeja o que a coleção não consegue invocar" do
    assert_empty plan(xyz("Sete", 7), xyz("Dragões", 4, "2 Level 4 Dragon monsters")).worth
  end

  it "escolhe para o Extra Deck só o que o deck invoca, do mais forte ao mais fraco, sem repetir as escolhidas" do
    two, three, four = [ 2, 3, 4 ].map { |rank| xyz("Xyz #{rank}", rank) }
    plan = plan(two, three, four, seeds: [ four ], strong: { "Xyz 3" => 2 })
    deck = monsters.first(3).index_with(9)

    assert_equal [ three, two ], plan.picks(deck, 15)
    assert_equal [ three ], plan.picks(deck, 1)
    assert_equal [ two ], plan.picks(deck.except(monsters.second), 15)
  end

  it "se uma carta do deck pede um monstro do Extra Deck, ele vai antes dos mais fortes" do
    two, three = [ 2, 3 ].map { |rank| xyz("Xyz #{rank}", rank) }
    helper = traits("Ajudante", level: 4, text: "You can target 1 \"Xyz 2\" Xyz Monster you control; it gains 500 ATK.")

    assert_equal [ two ], plan(two, three, strong: { "Xyz 3" => 2 }).picks(monsters.index_with(9).merge(helper => 3), 1)
  end

  it "o plano de Pêndulo só existe quando as duas escalas são do tema" do
    scales = [ 1, 8 ].map { |scale| traits("Escala #{scale}", types: %w[Pendulum Effect], level: 4, scale:) }

    assert plan(*scales, close: { "Escala 1" => 1, "Escala 8" => 1 }).pendulum.scale?(scales.first)
    assert_nil plan(*scales, close: { "Escala 1" => 1 }).pendulum
  end

  it "a escala escolhida que não tem família usa as que não prendem o deck a outra" do
    seed, free, bound = traits("Escolhida", scale: 1), traits("Livre", scale: 8), traits("Presa", scale: 9, pendulum_text: "You cannot Pendulum Summon monsters, except \"Trupe\" monsters.")
    pendulum = Decks::ExtraPlan.new([ seed ], [ seed, free, bound, *monsters ].index_with(3), Stand.new([ seed, free, bound ], {}, {}), Stand.new([], {}, {})).pendulum

    assert_equal([ true, true, false ], [ seed, free, bound ].map { |card| pendulum.scale?(card) })
  end
end
