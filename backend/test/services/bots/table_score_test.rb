require "test_helper"

class Bots::TableScoreTest < ActiveSupport::TestCase
  def score(lp: [ 8000, 8000 ], team: 0, **cards)
    engine = Object.new
    engine.define_singleton_method(:query_field) { lp.map { |value| { lp: value } } }
    engine.define_singleton_method(:query_location) { |team, location| cards.fetch([ { 4 => :monsters, 2 => :hand, 8 => :spells }[location], team ].join("_").to_sym, []) }
    Bots::TableScore.call(engine, team)
  end

  def monster(position, atk: 1000, defense: 500) = { position:, atk:, def: defense }

  it "o monstro em ataque vale o ATK, em defesa vale parte da DEF, e o virado tem valor fixo" do
    values = [ 0x1, 0x4, 0x8 ].map { |position| score(monsters_0: [ nil, monster(position) ]) - score }

    assert_equal [ 1000, 350, 700 ], values.map(&:round)
  end

  it "soma mesa, mão, magias e PV de um lado e desconta o que o outro tem, para os dois lados" do
    card = { code: 1 }
    table = { lp: [ 4000, 8000 ],
              monsters_0: [ nil, monster(0x1, atk: 2000) ], hand_0: [ card ] * 3, spells_0: [ card, nil ],
              monsters_1: [ monster(0x1, atk: 1500), monster(0x8) ], hand_1: [ card ], spells_1: [ card ] * 2 }

    assert_equal [ 2000 - 3000 + 1350 + 300 - 1000 + 600, 2200 - 2600 + 450 + 600 - 500 + 1200 ],
                 [ 0, 1 ].map { |team| score(team:, **table).round }
  end

  it "ATK que a carta não diz vale zero, e quem está em defesa não entra no ataque que vence" do
    assert_equal score, score(monsters_0: [ monster(0x1, atk: -2) ])
    assert_equal 350, (score(lp: [ 8000, 1 ], monsters_0: [ monster(0x4) ]) - score).round
  end

  it "tirar carta do outro conta, e a mesa dele vazia com ataque que vence vale mais que tudo" do
    assert_operator score(monsters_1: [ monster(0x1) ]), :<, score(monsters_1: [ monster(0x8) ])
    assert_equal 500, (score - score(spells_1: [ { code: 1 } ])).round
    assert_equal 9000, (score(lp: [ 8000, 1000 ], monsters_0: [ monster(0x1) ]) - score(monsters_0: [ monster(0x1) ])).round
    assert_equal 9000, (score(team: 1, lp: [ 1000, 8000 ], monsters_1: [ monster(0x1) ]) - score(team: 1, monsters_1: [ monster(0x1) ])).round
  end
end
