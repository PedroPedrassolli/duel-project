require "test_helper"

class Bots::TableScoreTest < ActiveSupport::TestCase
  def score(lp: [ 8000, 8000 ], **cards)
    engine = Object.new
    engine.define_singleton_method(:query_field) { lp.map { |value| { lp: value } } }
    engine.define_singleton_method(:query_location) { |team, location| cards.fetch([ { 4 => :monsters, 2 => :hand, 8 => :spells }[location], team ].join("_").to_sym, []) }
    Bots::TableScore.call(engine, 0)
  end

  def monster(position, atk: 1000, defense: 500) = { position:, atk:, def: defense }

  it "o monstro em ataque vale o ATK, em defesa vale parte da DEF, e o virado tem valor fixo" do
    values = [ 0x1, 0x4, 0x8 ].map { |position| score(monsters_0: [ nil, monster(position) ]) - score }

    assert_equal [ 1000, 350, 700 ], values.map(&:round)
  end

  it "tirar carta do outro conta, e a mesa dele vazia com ataque que vence vale mais que tudo" do
    assert_operator score(monsters_1: [ monster(0x1) ]), :<, score(monsters_1: [ monster(0x8) ])
    assert_equal 500, (score - score(spells_1: [ { code: 1 } ])).round
    assert_equal 9000, (score(lp: [ 8000, 1000 ], monsters_0: [ monster(0x1) ]) - score(monsters_0: [ monster(0x1) ])).round
  end
end
