require "test_helper"

class Duel::PendulumTest < ActiveSupport::TestCase
  STARGAZER = 94_415_058
  TIMEGAZER = 20_409_757
  GEMINI_ELF = 69_140_098
  RAIGEKI = 12_580_477
  HAND = Duel::Query::HAND
  SZONE = Duel::Query::SPELLS
  MZONE = Duel::Query::MONSTERS
  DOWN = DuelPuzzle::FACE_DOWN_DEFENSE

  before { Duel::Engine.any_instance.expects(:record_error).never }

  def idle_with(code, list, puzzle)
    prompt = puzzle.next_prompt
    assert_equal :select_idlecmd, prompt[:type]
    [ prompt, prompt[list].index { |card| card[:code] == code } ]
  end

  def puzzle(**options)
    cards = [ STARGAZER, TIMEGAZER, GEMINI_ELF, GEMINI_ELF ].map { |code| [ 0, code, HAND, 0, DOWN ] }
    DuelPuzzle.new(cards, **options).start
  end

  it "com as escalas 1 e 8 nos cantos, invoca os monstros de nível 2 a 7 da mão de uma vez" do
    duel = puzzle(pendulum: true)
    stats = Duel::Stats.new
    [ STARGAZER, TIMEGAZER ].each do |code|
      idle, index = idle_with(code, :activatable, duel)
      stats.update(duel.messages)
      duel.choose(idle, command: "activate", index:)
    end
    idle = duel.next_prompt
    stats.update(duel.messages)
    assert_equal [ STARGAZER, TIMEGAZER ].sort, duel.query_location(0, SZONE).values_at(0, 4).pluck(:code).sort
    scales = Duel::View.new(duel, 1).sides.first[:spells].values_at(0, 4).to_h { |card| card.values_at(:code, :scale) }
    assert_equal({ STARGAZER => 1, TIMEGAZER => 8 }, scales)
    assert Duel::View.new(duel, 1).to_h(turn: 1, turn_team: 0, phase: 0x04, prompt: nil, prompt_team: 0)[:pendulum]

    duel.choose(idle, command: "spsummon", index: idle[:spsummonable].index { |card| card[:location] == SZONE })
    prompt = duel.next_prompt
    while prompt[:type] != :select_idlecmd
      choice = prompt[:type] == :select_position ? { position: 1 } : { index: prompt[:selectable].index { |card| card[:code] == GEMINI_ELF } || -1 }
      stats.update(duel.messages)
      duel.choose(prompt, choice)
      prompt = duel.next_prompt
    end
    assert_equal [ 1, 2 ], stats.update(duel.messages).team(0).values_at("pendulum_summons", "special_summons")
    assert_equal 2, duel.query_location(0, MZONE).compact.count { |card| card[:code] == GEMINI_ELF }
  end

  it "a carta Pêndulo destruída no campo vai para o Extra com a face para cima, e os dois lados veem" do
    puzzle = DuelPuzzle.new([ [ 0, STARGAZER, MZONE, 0, DuelPuzzle::FACE_UP_ATTACK ], [ 0, RAIGEKI, HAND, 0, DOWN ], [ 1, STARGAZER, MZONE, 0, DuelPuzzle::FACE_UP_ATTACK ] ], pendulum: true).start
    idle, index = idle_with(RAIGEKI, :activatable, puzzle)
    assert_nil Duel::View.new(puzzle, 0).sides.first[:monsters].first[:scale]
    puzzle.choose(idle, command: "activate", index:)
    puzzle.next_prompt

    mine, theirs = Duel::View.new(puzzle, 0).sides
    assert_equal [ { code: STARGAZER, up: true } ], theirs[:extra_up]
    assert_equal [ [], nil ], mine.values_at(:extra_cards, :extra_up)
    assert_equal [ { code: STARGAZER, up: true } ], Duel::View.new(puzzle, 1).sides.last[:extra_cards]
  end

  it "sem a regra ligada, a carta Pêndulo não vira escala: os duelos de hoje não mudam" do
    _idle, index = idle_with(STARGAZER, :activatable, puzzle)

    assert_nil index
    assert_not Duel::View.new(puzzle, 0).to_h(turn: 1, turn_team: 0, phase: 0x04, prompt: nil, prompt_team: 0).key?(:pendulum)
  end

  it "reconhece pelo deck se o duelo precisa da regra" do
    assert Duel::Engine.pendulum?([ GEMINI_ELF, STARGAZER ])
    assert_not Duel::Engine.pendulum?([ GEMINI_ELF, 1 ])
  end

  it "a carta Pêndulo que aparece no duelo mostra a escala" do
    assert_equal [ 1, 5, %w[Pendulum Effect] ], Duel::CardSummary.call(STARGAZER).values_at(:scale, :level, :monster_types)
    assert_nil Duel::CardSummary.call(GEMINI_ELF)[:scale]
  end
end
