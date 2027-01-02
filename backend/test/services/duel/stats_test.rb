require "test_helper"

class Duel::StatsTest < ActiveSupport::TestCase
  HAND = Duel::Events::HAND
  DECK = Duel::Events::DECK
  GRAVE = Duel::Events::GRAVE
  BANISHED = Duel::Events::BANISHED
  MZONE = Duel::Stats::MONSTER_ZONE
  SZONE = Duel::Stats::SPELL_ZONE
  EFFECT = Duel::Stats::EFFECT
  TOON = 10
  TOKEN = 20
  UNION = 30
  QUICK_SPELL = 40
  MONSTER = 50
  SYNCHRO = 60
  SCALE = 70
  LINK = 80
  TYPES = { TOON => 0x1 | Duel::Stats::TOON, TOKEN => 0x1 | Duel::Stats::TOKEN, SYNCHRO => 0x1 | Duel::Stats::SYNCHRO, UNION => 0x1 | Duel::Stats::UNION,
            LINK => 0x1 | Duel::Stats::LINK, QUICK_SPELL => Duel::Stats::SPELL | Duel::Stats::QUICK_PLAY, SCALE => 0x1 | Duel::Stats::PENDULUM }.freeze

  let(:stats) { Duel::Stats.new(types: ->(code) { TYPES.fetch(code, 0x1) }, arrows: ->(code) { code == LINK ? 0x85 : 0 }) }

  def at(team, location, sequence = 0, position = 0x1) = { controller: team, location:, sequence:, position: }
  def move(code, from, to, reason = 0) = { type: "move", code:, from:, to:, reason: }
  def damage(team, amount) = { type: "lp", kind: "damage", team:, amount: }
  def battle(attacker, target = nil) = { type: "battle", attacker:, attack: 2500, target:, target_attack: 0 }
  def turn(team) = { type: "turn", team: }
  def link(team, code = MONSTER) = [ { type: "chain", code:, link: 1, **at(team, MZONE) }, { type: "chain_solving", link: 1 } ]

  it "ataque direto de Toon, golpe final e dano exato" do
    stats.apply([ move(TOON, at(0, HAND), at(0, MZONE)), battle(at(0, MZONE)), damage(1, 8000) ])

    assert_equal [ 8000, 8000, true, TOON ], stats.team(0).values_at("direct_damage", "toon_direct_damage", "exact_finish", "finisher")
    assert_equal [ false, nil ], stats.team(1).values_at("exact_finish", "finisher")
  end

  it "o golpe que passa do PV não é exato, e o ataque a um monstro não é direto" do
    stats.apply([ move(MONSTER, at(0, HAND), at(0, MZONE)), battle(at(0, MZONE), at(1, MZONE)), damage(1, 9000) ])

    assert_equal [ false, MONSTER, 9000, nil ], stats.team(0).values_at("exact_finish", "finisher", "max_attack_damage", "direct_damage")
  end

  it "o dano de efeito depois de uma corrente não é de batalha, e não tem carta do golpe final" do
    stats.apply([ battle(at(0, MZONE)), *link(0), damage(1, 8000) ])

    assert_equal [ 8000, nil, true, nil ], stats.team(0).values_at("effect_damage", "battle_damage", "exact_finish", "finisher")
  end

  it "virada, o maior dano num turno, PV recuperado e PV acertado direto" do
    stats.apply([ turn(0), damage(0, 3000), damage(0, 500), turn(1), damage(0, 1000), { type: "phase", phase: 8 },
                  { type: "lp", kind: "recover", team: 0, amount: 200 }, { type: "lp", kind: "cost", team: 1, amount: 1000 }, turn(0) ])
    assert_equal [ true, 200, 4500 ], stats.team(0).values_at("reversal", "recovered", "max_lp_deficit")
    assert_equal [ false, 3500, 3000 ], stats.team(1).values_at("reversal", "max_turn_damage", "max_hit")

    stats.update([ Duel::MessageParser::Message.new(type: 94, payload: [ 1, 100 ].pack("CL<")) ])
    assert_equal 3600, stats.team(1)["max_lp_deficit"]
  end

  it "cartas do oponente removidas, descartadas do deck e devolvidas para a mão por um efeito" do
    stats.apply([ *link(0), move(1, at(1, MZONE), at(1, BANISHED), EFFECT), move(2, at(1, GRAVE), at(1, BANISHED), EFFECT),
                  move(3, at(0, GRAVE), at(0, BANISHED), EFFECT | Duel::Stats::COST), move(4, at(0, MZONE, 1), at(0, BANISHED), EFFECT),
                  move(5, at(1, DECK), at(1, GRAVE), EFFECT), move(6, at(1, GRAVE), at(1, HAND), EFFECT),
                  move(7, at(0, SZONE), at(0, HAND), EFFECT), { type: "chain_solved", link: 1 }, { type: "chain_end" } ])

    assert_equal [ 2, 1, 1, 2 ], stats.team(0).values_at("banished", "banished_monsters", "deck_discards", "returned")
    assert_equal [ nil, nil ], stats.team(1).values_at("banished", "returned")
  end

  it "fora de corrente, a carta destruída ou removida por efeito é do oponente do dono" do
    stats.apply([ move(1, at(1, SZONE), at(1, GRAVE), EFFECT | Duel::Stats::DESTROY), move(2, at(1, MZONE), at(1, BANISHED), EFFECT),
                  move(3, at(1, GRAVE), at(1, HAND), EFFECT) ])

    assert_equal [ 1, nil, 1, nil ], stats.team(0).values_at("effect_destroyed", "effect_destroyed_monsters", "banished", "returned")
  end

  it "com zona adicional, só as cinco comuns enchem o campo" do
    stats.apply([ 0, 1, 2, 3, 5, 6 ].map { |zone| move(MONSTER, at(0, HAND), at(0, MZONE, zone)) })
    assert_nil stats.team(0)["full_field"]

    stats.apply([ move(MONSTER, at(0, HAND), at(0, MZONE, 4)) ])
    assert stats.team(0)["full_field"]
  end

  it "conta as Invocações-Link do duelo e o maior número delas num turno" do
    out = at(0, Duel::Events::EXTRA)
    stats.apply([ move(LINK, out, at(0, MZONE, 5)), move(LINK, out, at(0, MZONE, 0)), turn(1), turn(0), move(LINK, out, at(0, MZONE, 2)) ])

    assert_equal [ 3, 2, 3, 3 ], stats.team(0).values_at("link_summons", "max_turn_links", "biggest_link", "extra_summons")
    assert_nil stats.team(1)["link_summons"]
  end

  it "todas as zonas apontadas com monstro contam, dos dois lados da mesa e na zona adicional do rival" do
    stats.apply([ move(LINK, at(0, HAND), at(0, MZONE, 5)), move(MONSTER, at(0, HAND), at(0, MZONE, 0)), move(MONSTER, at(0, HAND), at(0, MZONE, 2)) ])
    assert_nil stats.team(0)["max_pointed_monsters"]

    stats.apply([ move(MONSTER, at(1, HAND), at(1, MZONE, 3)) ])
    assert_equal [ 3, nil ], [ 0, 1 ].map { |team| stats.team(team)["max_pointed_monsters"] }
  end

  it "duas cartas que trocam de lugar levam o nome junto (GXP-469)" do
    stats.apply([ move(TOON, at(0, HAND), at(0, MZONE, 0)), move(MONSTER, at(1, HAND), at(1, MZONE, 1)),
                  { type: "swap", cards: [ at(0, MZONE, 0), at(1, MZONE, 1) ] }, battle(at(1, MZONE, 1)), damage(0, 8000) ])

    assert_equal TOON, stats.team(1)["finisher"]
  end

  it "todas as zonas de monstro ocupadas e três cartas iguais; ficha não vale" do
    stats.apply([ MONSTER, MONSTER, MONSTER, 51, 52 ].each_with_index.map { |code, zone| move(code, at(1, HAND), at(1, MZONE, zone)) })
    stats.apply(Array.new(3) { |zone| move(TOKEN, at(0, 0), at(0, MZONE, zone)) })

    assert_equal [ true, true ], stats.team(1).values_at("full_field", "same_three")
    assert_equal [ nil, nil ], stats.team(0).values_at("full_field", "same_three")
  end

  it "invocações: virada, ficha e União; a Fusão revivida não é Invocação-Fusão" do
    special = ->(code) { { type: "summon", kind: "special", code:, **at(0, MZONE) } }
    stats.apply([ { type: "summon", kind: "flip", code: MONSTER, **at(0, MZONE) }, special.call(TOKEN), special.call(UNION) ])

    assert_equal [ 1, 2, 1, 1, nil, [ MONSTER, TOKEN, UNION ] ],
                 stats.team(0).values_at("flip_summons", "special_summons", "tokens", "unions", "fusion_summons", "summoned")
  end

  it "o que sai do Extra Deck para a mesa conta uma vez; o Sincro revivido não conta de novo" do
    stats.apply([ move(SYNCHRO, at(0, Duel::Events::EXTRA), at(0, MZONE)), move(SYNCHRO, at(0, MZONE), at(0, GRAVE)), move(SYNCHRO, at(0, GRAVE), at(0, MZONE)),
                  move(MONSTER, at(0, Duel::Events::EXTRA), at(0, MZONE, 1)), move(MONSTER, at(0, Duel::Events::EXTRA), at(0, GRAVE)) ])

    assert_equal [ 2, 1, nil ], stats.team(0).values_at("extra_summons", "synchro_summons", "xyz_summons")
  end

  it "a Invocação-Pêndulo conta uma vez, e só com as duas escalas mostradas antes" do
    scales = [ 0, 4 ].map { |corner| move(SCALE, at(0, HAND), at(0, SZONE, corner)) }
    show = [ 0, 4 ].map { |corner| { type: "selected", cards: [ at(0, SZONE, corner) ] } }
    summon = ->(zone, reason = Duel::Stats::SUMMON_RULE) { move(MONSTER, at(0, HAND), at(0, MZONE, zone), reason) }

    stats.apply([ *scales, *show, summon.call(0), summon.call(1) ])
    assert_equal 1, stats.team(0)["pendulum_summons"]

    stats.apply([ turn(1), turn(0), summon.call(2), show.first, summon.call(3), *show, { type: "chain_end" }, summon.call(4) ])
    assert_equal 1, stats.team(0)["pendulum_summons"]
  end

  it "o duelo que começou antes de uma conta nova existir continua de onde estava" do
    old = stats.apply([ damage(0, 500) ]).to_h.deep_dup
    old["state"].delete("scales")
    again = Duel::Stats.new(old, types: ->(_code) { 0x1 }).apply([ damage(0, 500), { type: "selected", cards: [ at(0, SZONE) ] }, move(MONSTER, at(0, HAND), at(0, MZONE), Duel::Stats::SUMMON_RULE) ])

    assert_equal 1000, again.team(0)["damage_taken"]
  end

  it "ataque negado e elo negado contam para quem negou, uma vez por elo" do
    stats.update([ Duel::MessageParser::Message.new(type: Duel::Stats::ATTACK_DISABLED, payload: "") ])
    stats.apply([ *link(1), { type: "chain_negated", link: 1 }, { type: "chain_negated", link: 1 }, { type: "chain_negated", link: 9 },
                  { type: "chain_solved", link: 1 }, { type: "chain_solved", link: 9 } ])

    assert_equal [ 1, nil ], [ stats.team(0)["negations"], stats.team(1)["used"] ]
    assert_equal 1, stats.team(1)["negations"]
  end

  it "magia rápida no turno do oponente, e a carta virada para cima que entra na corrente" do
    place = at(0, SZONE, 2, 0x5)
    stats.apply([ turn(1), move(QUICK_SPELL, at(0, HAND), at(0, SZONE, 2, 0xa)),
                  { type: "position", code: QUICK_SPELL, controller: 0, location: SZONE, sequence: 2, from: 0xa, to: 0x5 },
                  { type: "chain", code: QUICK_SPELL, link: 1, **place }, { type: "chain", code: QUICK_SPELL, link: 2, **place } ])

    assert_equal [ 1, 1, 2 ], stats.team(0).values_at("spells", "quick_spells_on_opponent_turn", "max_chain")
  end

  it "a moeda: acerta quem disse o lado que caiu; sem dizer, cara é acerto" do
    stats.apply([ { type: "coin_call", team: 0, call: Duel::Stats::TAILS }, { type: "coin", team: 0, results: [ 0 ] },
                  { type: "coin", team: 0, results: [ 1, 1, 0 ] }, { type: "coin", team: 0, results: [ 1 ] } ])

    assert_equal 3, stats.team(0)["coin_streak"]
  end

  it "o maior ATK é o do monstro virado para cima, e as contas voltam do banco como foram" do
    stats.sample(0, [ nil, { atk: 3000, position: 0x8 }, { atk: 2800, position: 0x1 } ])
    stats.apply([ { type: "position", code: MONSTER, controller: 0, location: MZONE, sequence: 3, from: 0x8, to: 0x1 }, { type: "win", player: 0 } ])
    again = Duel::Stats.new(JSON.parse(stats.to_h.to_json))

    assert_equal 2800, again.team(0)["max_atk"]
    assert_equal stats.to_h, again.to_h
  end
end
