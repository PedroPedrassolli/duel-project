require "test_helper"

class Duel::EventsTest < ActiveSupport::TestCase
  def engine_message(type, payload) = Duel::MessageParser::Message.new(type:, payload: payload.b)
  def loc(controller, location, sequence, position) = [ controller, location, sequence, position ].pack("CCL<L<")
  def at(controller, location, sequence, position) = { controller:, location:, sequence:, position: }

  subject { Duel::Events }

  it "lê da engine o que a mesa mostra e ignora o resto" do
    events = subject.from([
      engine_message(40, [ 1 ].pack("C")),
      engine_message(41, [ 0x08 ].pack("S<")),
      engine_message(90, [ 0, 2, 11, 0xA, 12, 0xA ].pack("CL<L<L<L<L<")),
      engine_message(60, [ 7 ].pack("L<") + loc(0, 4, 2, 1)),
      engine_message(62, [ 0 ].pack("L<") + loc(1, 4, 0, 8)),
      engine_message(54, [ 8 ].pack("L<") + loc(0, 8, 1, 10)),
      engine_message(50, [ 7 ].pack("L<") + loc(0, 4, 2, 1) + loc(0, 16, 0, 1) + [ 0x21 ].pack("L<")),
      engine_message(53, [ 7, 0, 4, 2, 1, 8 ].pack("L<CCCCC")),
      engine_message(2, [ 3, 0, 502 ].pack("CCQ<"))
    ])

    assert_equal [
      { type: "turn", team: 1 },
      { type: "phase", phase: 8 },
      { type: "draw", team: 0, codes: [ 11, 12 ] },
      { type: "summon", kind: "normal", code: 7, **at(0, 4, 2, 1) },
      { type: "summon", kind: "special", code: 0, **at(1, 4, 0, 8) },
      { type: "set", code: 8, **at(0, 8, 1, 10) },
      { type: "move", code: 7, from: at(0, 4, 2, 1), to: at(0, 16, 0, 1), reason: 0x21 },
      { type: "position", code: 7, controller: 0, location: 4, sequence: 2, from: 1, to: 8 }
    ], events
  end

  it "lê a corrente, o ataque, os PV e os sorteios" do
    events = subject.from([
      engine_message(70, [ 9 ].pack("L<") + loc(1, 8, 0, 1) + [ 1, 8, 0, 9 << 20, 1 ].pack("CCL<Q<L<")),
      engine_message(75, [ 1 ].pack("C")),
      engine_message(73, [ 1 ].pack("C")),
      engine_message(74, ""),
      engine_message(110, loc(0, 4, 2, 1) + loc(1, 4, 0, 1)),
      engine_message(110, loc(0, 4, 2, 1) + loc(0, 0, 0, 0)),
      engine_message(91, [ 1, 500 ].pack("CL<")),
      engine_message(92, [ 0, 300 ].pack("CL<")),
      engine_message(100, [ 0, 800 ].pack("CL<")),
      engine_message(94, [ 1, 4000 ].pack("CL<")),
      engine_message(31, [ 1, 1, 9, 0, 2, 0 ].pack("CL<L<CCL<")),
      engine_message(130, [ 0, 2, 1, 0 ].pack("CCCC")),
      engine_message(131, [ 1, 1, 4 ].pack("CCC")),
      engine_message(133, [ 2 + (1 << 2) ].pack("C")),
      engine_message(5, [ 1, 0 ].pack("CC"))
    ])

    assert_equal [
      { type: "chain", code: 9, **at(1, 8, 0, 1), description: 9 << 20, link: 1 },
      { type: "chain_negated", link: 1 },
      { type: "chain_solved", link: 1 },
      { type: "chain_end" },
      { type: "attack", attacker: at(0, 4, 2, 1), target: at(1, 4, 0, 1) },
      { type: "attack", attacker: at(0, 4, 2, 1), target: nil },
      { type: "lp", kind: "damage", team: 1, amount: 500 },
      { type: "lp", kind: "recover", team: 0, amount: 300 },
      { type: "lp", kind: "cost", team: 0, amount: 800 },
      { type: "lp", kind: "set", team: 1, amount: 4000 },
      { type: "reveal", team: 1, cards: [ { code: 9, controller: 0, location: 2, sequence: 0 } ] },
      { type: "coin", team: 0, results: [ 1, 0 ] },
      { type: "dice", team: 1, results: [ 4 ] },
      { type: "hands", hands: [ 2, 1 ] },
      { type: "win", player: 1, reason: 0 }
    ], events
  end

  it "lê os alvos e as cartas que o efeito escolheu, com o lugar de cada uma (GXP-149)" do
    events = subject.from([
      engine_message(83, [ 2 ].pack("L<") + loc(1, 4, 0, 1) + loc(1, 8, 2, 10)),
      engine_message(80, [ 1 ].pack("L<") + loc(0, 16, 3, 1))
    ])

    assert_equal [
      { type: "target", cards: [ at(1, 4, 0, 1), at(1, 8, 2, 10) ] },
      { type: "selected", cards: [ at(0, 16, 3, 1) ] }
    ], events
  end

  it "lê as cartas reveladas aos dois do topo do Deck e do Extra e o valor que a carta guarda (GXP-236)" do
    events = subject.from([
      engine_message(30, [ 0, 1, 9, 0, 1, 39 ].pack("CL<L<CCL<")),
      engine_message(42, [ 1, 1, 11, 1, 64, 0 ].pack("CL<L<CCL<")),
      engine_message(160, loc(0, 8, 0, 5) + [ 5, 3000 ].pack("CQ<")),
      engine_message(160, loc(1, 8, 2, 5) + [ 2, 44_095_762 ].pack("CQ<")),
      engine_message(160, loc(0, 4, 1, 1) + [ 6, 9 << 20 ].pack("CQ<"))
    ])

    assert_equal [
      { type: "reveal", team: 0, cards: [ { code: 9, controller: 0, location: 1, sequence: 39 } ], public: true },
      { type: "reveal", team: 1, cards: [ { code: 11, controller: 1, location: 64, sequence: 0 } ], public: true },
      { type: "hint", **at(0, 8, 0, 5), kind: "number", value: 3000 },
      { type: "hint", **at(1, 8, 2, 5), kind: "card", value: 44_095_762 },
      { type: "note", **at(0, 4, 1, 1), value: 9 << 20, added: true }
    ], events
  end

  it "lê os efeitos em vigor na carta e no jogador, quando entram e quando saem (GXP-342)" do
    events = subject.from([
      engine_message(160, loc(1, 4, 2, 1) + [ 7, 3206 ].pack("CQ<")),
      engine_message(165, [ 1, 6, 9 << 20 ].pack("CCQ<"))
    ])

    assert_equal [ { type: "note", **at(1, 4, 2, 1), value: 3206, added: false }, { type: "note", controller: 1, value: 9 << 20, added: true } ], events
  end

  it "lê na carta o resultado da moeda que vale enquanto ela fica no campo (GXP-258)" do
    events = subject.from([
      engine_message(160, loc(0, 4, 1, 1) + [ 6, 62 ].pack("CQ<")),
      engine_message(160, loc(1, 4, 0, 1) + [ 6, 63 ].pack("CQ<")),
      engine_message(160, loc(0, 4, 1, 1) + [ 7, 62 ].pack("CQ<"))
    ])

    assert_equal [
      { type: "hint", **at(0, 4, 1, 1), kind: "coin", value: 62 },
      { type: "hint", **at(1, 4, 0, 1), kind: "coin", value: 63 },
      { type: "hint", **at(0, 4, 1, 1), kind: "coin", value: 0 }
    ], events
  end

  it "o combate que não derruba ninguém vira aviso, com as cartas que protegeram; ataque direto e destruição não viram" do
    fighter = ->(sequence, falls) { loc(sequence, 4, 0, 1) + [ 1000, 1000, falls ].pack("L<L<C") }
    shield = ->(code) { engine_message(2, [ 10, 0, code ].pack("CCQ<")) }
    other_hint = engine_message(2, [ 9, 0, 42 ].pack("CCQ<"))
    events = subject.from([
      shield.(5), other_hint, shield.(7), shield.(7), engine_message(111, fighter.(0, 1) + fighter.(1, 0)),
      shield.(8), other_hint, engine_message(111, fighter.(0, 0) + fighter.(1, 0)),
      engine_message(111, fighter.(0, 0) + fighter.(1, 1)),
      engine_message(111, fighter.(0, 0) + ("\0" * 19))
    ])

    assert_equal [ { type: "battle", codes: [ 7 ] }, { type: "battle", codes: [] } ], events
  end

  it "carta do Deck revelada a um só jogador fica escondida do outro; a revelada aos dois, não (GXP-236)" do
    reveal = { type: "reveal", team: 1, cards: [ { code: 9, controller: 0, location: 1, sequence: 27 }, { code: 8, controller: 0, location: 2, sequence: 0 } ] }

    assert_equal [ 9, 8 ], subject.mask(reveal, 1)[:cards].pluck(:code)
    assert_equal [ 0, 8 ], subject.mask(reveal, 0)[:cards].pluck(:code)
    assert_equal [ 9, 8 ], subject.mask(reveal.merge(public: true), 0)[:cards].pluck(:code)

    hint = { type: "hint", code: 7, **at(1, 8, 0, 10), kind: "number", value: 1 }
    assert_equal [ 7, 0 ], [ subject.mask(hint, 1)[:code], subject.mask(hint, 0)[:code] ]
  end

  it "separa as cartas reveladas a um jogador, somando as reveladas aos dois (GXP-236)" do
    messages = [
      engine_message(31, [ 1, 1, 9, 0, 1, 27 ].pack("CL<L<CCL<")),
      engine_message(31, [ 0, 1, 8, 1, 2, 0 ].pack("CL<L<CCL<")),
      engine_message(30, [ 0, 1, 7, 0, 1, 39 ].pack("CL<L<CCL<"))
    ]

    assert_equal [ 9, 7 ], subject.revealed(messages, 1).pluck(:code)
    assert_equal [ 8, 7 ], subject.revealed(messages, 0).pluck(:code)
  end

  it "o alvo com a face para baixo só o dono vê qual é" do
    target = { type: "target", cards: [ { code: 7, **at(1, 4, 0, 1) }, { code: 8, **at(1, 8, 2, 10) }, { code: 9, **at(1, 16, 0, 1) } ] }

    assert_equal([ 7, 0, 9 ], subject.mask(target, 0)[:cards].pluck(:code))
    assert_equal([ 7, 8, 9 ], subject.mask(target, 1)[:cards].pluck(:code))
  end

  it "esconde de cada lado o que ele não vê, como a mesa" do
    draw = { id: 4, type: "draw", team: 0, codes: [ 11, 12 ] }
    assert_equal draw, subject.mask(draw, 0)
    assert_equal({ id: 4, type: "draw", team: 0, count: 2 }, subject.mask(draw, 1))

    set = { type: "set", code: 8, **at(0, 8, 1, 10) }
    assert_equal 8, subject.mask(set, 0)[:code]
    assert_equal 0, subject.mask(set, 1)[:code]

    move = ->(from, to) { subject.mask({ type: "move", code: 7, from:, to:, reason: 0 }, 1)[:code] }
    assert_equal 7, move.call(at(0, 2, 0, 0), at(0, 16, 0, 1)), "da mão para o cemitério: à vista"
    assert_equal 7, move.call(at(0, 4, 2, 1), at(0, 2, 0, 0)), "do campo, com a face para cima, para a mão"
    assert_equal 0, move.call(at(0, 1, 0, 0), at(0, 2, 0, 0)), "do deck para a mão"
    assert_equal 0, move.call(at(0, 4, 2, 8), at(0, 2, 0, 0)), "virada no campo, para a mão"
    assert_equal 0, move.call(at(0, 2, 0, 0), at(0, 32, 0, 8)), "banida com a face para baixo"

    position = ->(from, to) { subject.mask({ type: "position", code: 7, controller: 0, location: 4, sequence: 2, from:, to: }, 1)[:code] }
    assert_equal 7, position.call(8, 1), "virou para cima"
    assert_equal 0, position.call(8, 2), "continua virada"
  end

  it "lê os dois monstros que trocam de lugar, e o virado para baixo só o dono vê qual é (GXP-469)" do
    events = subject.from([ engine_message(55, [ 7 ].pack("L<") + loc(0, 4, 2, 1) + [ 8 ].pack("L<") + loc(1, 4, 0, 8)) ])

    assert_equal [ { type: "swap", cards: [ { code: 7, **at(0, 4, 2, 1) }, { code: 8, **at(1, 4, 0, 8) } ] } ], events
    assert_equal [ [ 7, 0 ], [ 7, 8 ] ], [ 0, 1 ].map { |viewer| subject.mask(events.first, viewer)[:cards].pluck(:code) }
  end

  it "lê as zonas travadas dos dois lados, de monstro, extra e de magia (GXP-469)" do
    flag = (1 << 2) | (1 << 5) | (1 << 9) | (1 << 16) | (1 << 28)
    zones = [ [ 0, 4, 2 ], [ 0, 4, 5 ], [ 0, 8, 1 ], [ 1, 4, 0 ], [ 1, 8, 4 ] ].map { |controller, location, sequence| { controller:, location:, sequence: } }

    assert_equal [ { type: "locked_zones", zones: } ], subject.from([ engine_message(56, [ flag ].pack("L<")) ])
    assert_equal [ { type: "locked_zones", zones: [] } ], subject.from([ engine_message(56, [ 0 ].pack("L<")) ])
  end
end
