require "test_helper"

class Bots::RehearsalTest < ActiveSupport::TestCase
  GEMINI_ELF = 69_140_098
  MYSTIC_TOMATO = 83_011_277
  STARGAZER = 94_415_058
  TIMEGAZER = 20_409_757
  POLYMERIZATION = 24_094_653
  HAND = Duel::Query::HAND
  MZONE = Duel::Query::MONSTERS
  UP = DuelPuzzle::FACE_UP_ATTACK
  DOWN = DuelPuzzle::FACE_DOWN_DEFENSE
  Result = Bots::Rehearsal::Result

  let(:useless) { Array.new(2) { { main: [ POLYMERIZATION ] * 40, extra: [] } } }

  def later(seconds) = Process.clock_gettime(Process::CLOCK_MONOTONIC) + seconds

  def rehearse(cards, turn: 2, deadline: later(60), old_steps: [], **options)
    session = PuzzleSession.new(cards, turn:, decks: useless, **options)
    rehearsal = Bots::Rehearsal.new(session:, runs: 40, team: session.turn_team, random: Random.new(1), codes: [ POLYMERIZATION ])
    rehearsal.best_steps(old_steps, deadline:, turn:, phase: "main1")
  end

  def commands(steps) = steps.filter_map { |step| step.choice[:command] }

  def openings(results)
    seen = []
    Bots::TurnRun.any_instance.stubs(:play).with { |opening| seen << opening }.returns(*results)
    yield
    seen
  end

  it "ensaia o turno inteiro: invoca, vai para a batalha e vence" do
    assert_equal %w[summon battle attack], commands(rehearse([ [ 1, GEMINI_ELF, HAND, 0, DOWN ] ], starting_lp: 1900))
  end

  it "olha o turno seguinte do oponente: o monstro fraco entra em defesa, porque em ataque morreria" do
    cards = [ [ 1, MYSTIC_TOMATO, HAND, 0, DOWN ], [ 0, GEMINI_ELF, MZONE, 0, UP ] ]

    assert_equal %w[mset end], commands(rehearse(cards))
  end

  it "põe as duas escalas e faz a Invocação-Pêndulo" do
    cards = [ STARGAZER, TIMEGAZER, GEMINI_ELF, GEMINI_ELF ].map { |code| [ 0, code, HAND, 0, DOWN ] }

    assert_equal %w[activate activate spsummon], commands(rehearse(cards, turn: 1, pendulum: true)).first(3)
  end

  it "com tempo, ensaia o número de vezes pedido" do
    assert_equal 40, openings([ Result.new(score: 1, steps: []) ]) { rehearse([]) }.size
  end

  it "com o tempo do turno esgotado, ensaia uma vez só" do
    assert_equal 1, openings([ Result.new(score: 1, steps: []) ]) { rehearse([], deadline: later(-1)) }.size
  end

  it "de vários ensaios, fica com o que deixou a mesa melhor" do
    results = [ 3, 9, 5 ].map { |score| Result.new(score:, steps: [ stub(move: stub(command?: true), score:) ]) }

    openings(results) { assert_equal 9, rehearse([]).sole.score }
  end

  it "começa pelas jogadas do ensaio anterior e depois varia as do melhor: corta, tira uma ou põe outra no meio" do
    first, answer, second = [ true, false, true ].map { |command| stub(command?: command) }
    steps = [ first, answer, second ].map { |move| stub(move:) }
    seen = openings([ Result.new(score: 1, steps:) ]) { rehearse([], old_steps: steps) }
    free = Bots::Move::ANYTHING

    assert_equal [ [ first, answer, second ], *[ [] ] * 13 ], seen.first(14)
    assert_equal [ [], [ first, answer ], [ second ], [ free, first, answer, second ], [ first, answer, free, second ] ].to_set, seen.drop(14).to_set
  end

  it "a pergunta guardada diz o lugar da carta do outro, nunca qual é" do
    mine = { code: 11, controller: 0, location: 2, sequence: 1 }
    theirs = { code: 22, controller: 1, location: 8, sequence: 3 }

    question = Bots::Rehearsal.question({ type: "select_card", cards: [ mine, theirs ] }, 0)
    assert_equal [ :select_card, [ 11, [ 1, 8, 3 ] ] ], [ question.first, question[1].compact.sole ]
  end

  it "a resposta sobre o efeito de uma carta não serve para o de outra (GXP-470)" do
    first, same, other = [ 11, 11, 22 ].map { |code| Bots::Rehearsal.question({ type: "select_effectyn", code: }, 0) }

    assert_equal first, same
    assert_not_equal first, other
  end
end
