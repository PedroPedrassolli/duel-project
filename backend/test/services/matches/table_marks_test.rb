require "test_helper"

class Matches::TableMarksTest < ActiveSupport::TestCase
  CHANGE_OF_HEART = 4_031_928
  SNATCH_STEAL = 45_986_603
  MZONE = Duel::Query::MONSTERS
  GRAVE = Duel::Query::GRAVE
  VISER_DES = 56_043_446
  WAVE_MOTION_CANNON = 38_992_735
  SPOT = { controller: 1, location: MZONE, sequence: 2 }.freeze

  def place(controller, location, sequence) = { controller:, location:, sequence: }
  def link(number, code) = { type: "chain", code:, link: number, **place(0, 8, number) }
  def move(from, to) = { type: "move", from:, to: }
  def count(value, code: VISER_DES) = { type: "hint", code:, kind: "turn", value:, **SPOT }
  def turns(number) = [ { type: "turn", team: 0 } ] * number
  def marks(*events, chain: [], hints: []) = Matches::TableMarks.new(chain, hints).follow(events)

  it "cada elo sai da corrente quando resolve, e o fim da corrente leva o resto" do
    chain = marks(link(1, 10), link(2, 20)).chain
    solved = marks({ type: "chain_solved", link: 2 }, chain:).chain

    assert_equal [ 10 ], solved.pluck(:code)
    assert_empty marks({ type: "chain_end" }, chain: solved).chain
  end

  it "o alvo e a anulação ficam só no elo deles" do
    chain = marks(link(1, 10), link(2, 20), { type: "target", cards: [ { **place(1, MZONE, 3), code: 5 } ] }, { type: "chain_negated", link: 1 }).chain

    assert_equal [ nil, [ place(1, MZONE, 3) ] ], chain.pluck(:targets)
    assert_equal [ true, nil ], chain.pluck(:negated)
    assert_empty marks({ type: "target", cards: [ place(1, MZONE, 3) ] }).chain
  end

  it "o monstro tomado leva o aviso da carta que está resolvendo, não o da última da corrente" do
    taken = move(place(1, MZONE, 0), place(0, MZONE, 2))
    chain = marks(link(1, SNATCH_STEAL), link(2, CHANGE_OF_HEART)).chain

    assert_equal [ { **place(0, MZONE, 2), kind: "control", value: SNATCH_STEAL, until: "while_source" } ],
                 marks({ type: "chain_solving", link: 1 }, taken, chain:).hints
    assert_equal [ CHANGE_OF_HEART ], marks(taken, chain:).hints.pluck(:value)
  end

  it "não é monstro tomado o que troca de zona do mesmo lado, vai para o Cemitério do dono ou anda fora de corrente" do
    chain = marks(link(1, CHANGE_OF_HEART)).chain
    moves = [ move(place(0, MZONE, 0), place(0, MZONE, 1)), move(place(0, MZONE, 0), place(1, GRAVE, 0)) ]

    moves.each { |event| assert_empty marks(event, chain:).hints }
    assert_empty marks(move(place(1, MZONE, 0), place(0, MZONE, 2))).hints
    assert_empty marks({ type: "chain_solving", link: 1 }, { type: "chain_end" }, move(place(1, MZONE, 0), place(0, MZONE, 2)), chain:).hints
  end

  it "a contagem de turnos some quando chega no total, porque o efeito acabou" do
    counting = marks(count(1), *turns(2), count(2)).hints

    assert_equal [ 2 ], counting.pluck(:value)
    assert_empty marks(*turns(2), count(3), hints: counting).hints
  end

  it "a contagem que passa uma rodada inteira parada some, e a que anda a cada rodada fica" do
    assert_equal [ 1 ], marks(count(1), *turns(2)).hints.pluck(:value)
    assert_empty marks(count(1), *turns(3)).hints
    assert_equal [ 6 ], marks(*(1..6).flat_map { |value| [ count(value, code: WAVE_MOTION_CANNON), *turns(2) ] }).hints.pluck(:value)
  end

  it "o valor declarado fica o duelo inteiro, até a carta sair ou virar para baixo" do
    declared = { type: "hint", code: 5, kind: "race", value: 1, **SPOT }
    turned = { type: "position", code: 5, **SPOT }
    hints = marks(declared, *turns(9)).hints

    assert_equal [ 1 ], hints.pluck(:value)
    assert_equal hints, marks({ **turned, from: 0x1, to: 0x4 }, hints:).hints
    assert_empty marks({ **turned, from: 0x1, to: 0x8 }, hints:).hints
  end
end
