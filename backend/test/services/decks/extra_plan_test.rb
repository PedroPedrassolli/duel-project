require "test_helper"

class Decks::ExtraPlanTest < ActiveSupport::TestCase
  Stand = Data.define(:candidates, :close, :strong, :bases) do
    def initialize(candidates:, close:, strong:, bases: []) = super
    def follows(traits) = close.fetch(traits.name, 0)
    def family?(traits) = follows(traits) >= 1
    def ours?(traits) = family?(traits)
    def asked?(_traits) = false
    def enough? = close.any?
    def of(traits) = strong.fetch(traits.name, 0)
  end

  def traits(name, types: %w[Effect], **card) = Decks::Traits.new(Card.new(name:, card_type: "Monster", monster_types: types, **card), [])
  def xyz(name, rank, text = "2 Level #{rank} monsters") = traits(name, types: %w[Xyz], level: rank, text:)

  def plan(*extra, seeds: [], close: {}, strong: {}, bases: [], needed: [])
    stand = Stand.new([ *monsters, *extra ], close, strong, bases)
    Decks::ExtraPlan.new(seeds, monsters.index_with(3), stand, stand, needed)
  end

  let(:monsters) { [ 2, 3, 4, 5, 6 ].map { |level| traits("Nível #{level}", level:) } }

  it "só a invocação do arquétipo puxa o deck, e a de fora só entra se der" do
    ours, other = xyz("Do tema", 4), xyz("De fora", 4)

    assert_equal({ "Do tema" => 5, "De fora" => 0 }, plan(ours, other, close: { "Do tema" => 1 }, strong: { "De fora" => 5 }).worth.transform_keys(&:name))
  end

  it "o monstro do Extra Deck que a escolhida pede em campo puxa o deck como o do arquétipo" do
    asked, other = xyz("Pedido", 4), xyz("De fora", 3)

    assert_equal({ "Pedido" => 5, "De fora" => 0 }, plan(asked, other, needed: [ asked ]).worth.transform_keys(&:name))
  end

  it "não planeja o que a coleção não consegue invocar" do
    assert_empty plan(xyz("Sete", 7), xyz("Dragões", 4, "2 Level 4 Dragon monsters")).worth
  end

  it "escolhe do plano só o que o deck invoca, do mais forte ao mais fraco, sem repetir as escolhidas" do
    two, three, four = [ 2, 3, 4 ].map { |rank| xyz("Xyz #{rank}", rank) }
    plan = plan(two, three, four, seeds: [ four ], close: { "Xyz 2" => 1, "Xyz 3" => 1 }, strong: { "Xyz 3" => 2 })
    deck = monsters.first(3).index_with(9)

    assert_equal [ three, two ], plan.picks(deck, 15)
    assert_equal [ three ], plan.picks(deck, 1)
    assert_equal [ two ], plan.picks(deck.except(monsters.second), 15)
  end

  it "não enche o Extra Deck com monstro de fora só porque o deck consegue invocar" do
    outsiders = Array.new(15) { |number| xyz("De fora #{number}", 4) }

    assert_empty plan(*outsiders, strong: { "De fora 1" => 5 }).picks(monsters.index_with(9), 15)
  end

  it "quando o plano tem menos de três, completa até três com os que servem em qualquer deck" do
    tools = [ "Castel, the Skyblaster Musketeer", "Gagaga Cowboy", "Diamond Dire Wolf", "Abyss Dweller" ].map { |name| xyz(name, 4) }
    ours = Array.new(4) { |number| xyz("Do tema #{number}", 4) }
    picks = [ 0, 2, 4 ].map { |amount| plan(*tools, *ours.first(amount), close: ours.to_h { |traits| [ traits.name, 1 ] }).picks(monsters.index_with(9), 15).partition { |traits| ours.include?(traits) } }

    assert_equal [ [ 0, 3 ], [ 2, 1 ], [ 4, 0 ] ], picks.map { |plan| plan.map(&:size) }
    assert_equal tools.first, picks.second.last.sole
  end

  it "se uma carta do deck pede um monstro do Extra Deck, ele vai antes dos mais fortes" do
    two, three = [ 2, 3 ].map { |rank| xyz("Xyz #{rank}", rank) }
    helper = traits("Ajudante", level: 4, text: "You can target 1 \"Xyz 2\" Xyz Monster you control; it gains 500 ATK.")

    assert_equal [ two ], plan(two, three, strong: { "Xyz 3" => 2 }).picks(monsters.index_with(9).merge(helper => 3), 1)
  end

  it "no Extra Deck, o monstro do arquétipo e o que uma carta pede pelo nome da família vão antes dos de fora" do
    ours, masked, other = xyz("Do tema", 4), xyz("Mascarado Azul", 4), xyz("De fora", 4)
    change = traits("Troca", level: 4, text: "Special Summon 1 \"Mascarado\" monster from your Extra Deck.")

    assert_equal [ ours ], plan(ours, other, close: { "Do tema" => 1 }, strong: { "De fora" => 1 }).picks(monsters.index_with(9), 1)
    assert_equal [ masked ], plan(masked, other, strong: { "De fora" => 1 }).picks(monsters.index_with(9).merge(change => 3), 1)
  end

  it "o monstro de que a escolhida nasce vai para o Extra Deck mesmo quando o deck não o invoca" do
    base, other = xyz("Base", 7), xyz("De fora", 4)
    deck = monsters.index_with(9)

    assert_empty plan(base, other).picks(deck, 15)
    assert_equal [ base ], plan(base, other, bases: [ base ]).picks(deck, 15)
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

  it "o Link que gasta outro Link só entra junto de um que sirva" do
    equimax = traits("Equimax", types: %w[Link Effect], link: 3, text: "2+ Effect Monsters, including a Link Monster")
    small = traits("Link 2", types: %w[Link], link: 2, text: "2 monsters")
    deck = monsters.first(3).index_with(9)

    picks = ->(cards, room) { plan(*cards, close: { "Equimax" => 1, "Link 2" => 1 }, strong: { "Equimax" => 3 }).picks(deck, room) }

    assert_empty picks.call([ equimax ], 15)
    assert_equal [ equimax, small ], picks.call([ equimax, small ], 15)
    assert_equal [ small ], picks.call([ equimax, small ], 1)
  end

  it "o deck de Pêndulo só tem Link se o jogador escolher, porque com Link o Pêndulo do Extra perde as zonas" do
    link, strong = traits("Link 2", types: %w[Link], link: 2, text: "2 monsters"), xyz("Xyz 4", 4)
    other = traits("Outro Link 2", types: %w[Link], link: 2, text: "2 monsters")
    scales = [ 1, 1, 8, 8 ].each_with_index.map { |scale, index| traits("Escala #{scale} #{index}", scale:, level: 4) }
    extra = lambda do |seeds, main|
      stand = Stand.new([ *main, link, strong ], [ *scales, link, strong ].to_h { |traits| [ traits.name, 1 ] }, {})
      Decks::ExtraPlan.new(seeds, main.index_with(3), stand, stand).picks(main.index_with(3), 15).map(&:name)
    end

    assert_equal [ "Xyz 4" ], extra.call([ scales.first ], scales + monsters)
    assert_includes extra.call([ scales.first, other ], scales + monsters), "Link 2"
    assert_includes extra.call([ monsters.third ], monsters), "Link 2"
  end
end
