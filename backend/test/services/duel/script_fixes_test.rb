require "test_helper"

class Duel::ScriptFixesTest < ActiveSupport::TestCase
  MONKEYBOARD = 17_330_916
  BIT_BITE_TURTLE = 89_113_320
  SEPHYLON = 8_967_776
  PYRO_CLOCK = 1_082_946
  FRANKENDERP = 27_995_943
  PENDULUM_SORCERER = 47_075_569
  SPLENDID_VENUS = 5_645_210
  SWORDS_OF_REVEALING_LIGHT = 72_302_403
  RELOAD = 22_589_918
  DD_CROW = 24_508_238
  MYSTICAL_SPACE_TYPHOON = 5_318_639
  JAR_OF_GREED = 83_968_380
  HAND = Duel::Query::HAND
  MZONE = Duel::Query::MONSTERS
  SZONE = Duel::Query::SPELLS
  GRAVE = Duel::Query::GRAVE
  UP = DuelPuzzle::FACE_UP_ATTACK
  DOWN = DuelPuzzle::FACE_DOWN_DEFENSE
  LISTS = { "activate" => :activatable, "summon" => :summonable }.freeze

  before { Duel::Engine.any_instance.expects(:record_error).never }

  def in_hand(*codes) = codes.map { |code| [ 0, code, HAND, 0, DOWN ] }

  def play(puzzle, actions, response:, target: nil)
    resolved = []
    loop do
      prompt = puzzle.next_prompt
      resolved.concat(Duel::Events.from(puzzle.messages).select { |event| event[:type] == "chain_solved" })
      return [ prompt, resolved.size ] if prompt[:type] == :select_idlecmd && actions.empty?

      puzzle.choose(prompt, choice(prompt, actions, response, target))
    end
  end

  def choice(prompt, actions, response, target)
    case prompt[:type]
    when :select_idlecmd
      command, code, location = actions.shift
      { command:, index: prompt[LISTS.fetch(command)].index { |card| card.values_at(:code, :location) == [ code, location ] } }
    when :select_chain then { index: (prompt[:chains].pluck(:code).index(response) if actions.empty?) || -1 }
    when :select_card then { indexes: [ prompt[:cards].pluck(:code).index(target) ] }
    when :select_effectyn then { yes: true }
    end
  end

  it "a Monkeyboard resolve sem erro se a Reload troca a mão em resposta" do
    puzzle = DuelPuzzle.new(in_hand(MONKEYBOARD, PENDULUM_SORCERER, RELOAD)).start
    _, resolved = play(puzzle, [ [ "activate", MONKEYBOARD, HAND ] ], response: RELOAD)

    assert_equal 2, resolved
    assert_equal [ DuelPuzzle::FILLER ], puzzle.query_location(0, HAND).pluck(:code).uniq
  end

  it "a Bit Bite Turtle resolve sem erro se a Reload troca a mão em resposta" do
    puzzle = DuelPuzzle.new(in_hand(BIT_BITE_TURTLE, PENDULUM_SORCERER, RELOAD), pendulum: true).start
    _, resolved = play(puzzle, [ [ "activate", BIT_BITE_TURTLE, HAND ], [ "activate", BIT_BITE_TURTLE, SZONE ] ], response: RELOAD)

    assert_equal 3, resolved
    assert_equal [ DuelPuzzle::FILLER ], puzzle.query_location(0, HAND).pluck(:code).uniq
  end

  it "o Sephylon resolve sem erro se o D.D. Crow bane em resposta a única Fada do Cemitério" do
    puzzle = DuelPuzzle.new([ [ 0, SEPHYLON, MZONE, 0, UP ], [ 0, SPLENDID_VENUS, GRAVE, 0, UP ], [ 1, DD_CROW, HAND, 0, DOWN ] ]).start
    _, resolved = play(puzzle, [ [ "activate", SEPHYLON, MZONE ] ], response: DD_CROW, target: SPLENDID_VENUS)

    assert_equal 2, resolved
    assert_equal [ SEPHYLON ], puzzle.query_location(0, MZONE).compact.pluck(:code)
  end

  it "o Pyro Clock of Destiny resolve sem erro se a carta que conta turnos é destruída em resposta" do
    cards = in_hand(SWORDS_OF_REVEALING_LIGHT, MYSTICAL_SPACE_TYPHOON) + [ [ 0, PYRO_CLOCK, SZONE, 1, DOWN ] ]
    puzzle = DuelPuzzle.new(cards).start
    actions = [ [ "activate", SWORDS_OF_REVEALING_LIGHT, HAND ], [ "activate", PYRO_CLOCK, SZONE ] ]
    _, resolved = play(puzzle, actions, response: MYSTICAL_SPACE_TYPHOON, target: SWORDS_OF_REVEALING_LIGHT)

    assert_equal 3, resolved
    assert_empty puzzle.query_location(0, SZONE).compact
  end

  it "o Dr. Frankenderp resolve sem erro se o Jar of Greed compra em resposta a última carta do Deck" do
    decks = [ { main: [ DuelPuzzle::FILLER ] * 7 }, { main: [ DuelPuzzle::FILLER ] * 40 } ]
    puzzle = DuelPuzzle.new(in_hand(FRANKENDERP) + [ [ 0, JAR_OF_GREED, SZONE, 1, DOWN ] ], decks:).start
    _, resolved = play(puzzle, [ [ "summon", FRANKENDERP, HAND ] ], response: JAR_OF_GREED)

    assert_equal 2, resolved
    assert_empty puzzle.query_location(0, Duel::Query::DECK)
  end
end
