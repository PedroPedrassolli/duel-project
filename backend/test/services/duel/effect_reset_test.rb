require "test_helper"

class Duel::EffectResetTest < ActiveSupport::TestCase
  ZEFRAATH = 29_432_356
  ZEFRAS = [ 58_990_362, 96_223_501, 57_777_714 ].freeze
  SCALES = [ 22_617_205, 95_401_059 ].freeze
  TYPHOON = 5_318_639
  TIMES = 60

  before { Duel::Engine.any_instance.expects(:record_error).never }

  def play(duel, command, list, code)
    idle = duel.next_prompt
    duel.choose(idle, command:, index: idle[list].index { |card| card[:code] == code })
  end

  def duel_after_zefraath
    field = ZEFRAS.each_with_index.map { |code, zone| [ 0, code, Duel::Query::MONSTERS, zone, DuelPuzzle::FACE_UP_ATTACK ] }
    hand = [ ZEFRAATH, TYPHOON, *SCALES ].map { |code| [ 0, code, Duel::Query::HAND, 0, DuelPuzzle::FACE_DOWN_DEFENSE ] }
    duel = DuelPuzzle.new([ *field, *hand ], pendulum: true).start
    play(duel, "activate", :activatable, ZEFRAATH)
    duel.choose(duel.next_prompt, index: 0)
    duel.choose(duel.next_prompt, indexes: [ 0 ])
    SCALES.each { |code| play(duel, "activate", :activatable, code) }
    play(duel, "spsummon", :spsummonable, ZEFRAATH)
    duel.choose(duel.next_prompt, position: DuelPuzzle::FACE_UP_ATTACK)
    duel.choose(duel.next_prompt, command: "end")
    duel.next_prompt
    duel
  end

  it "o turno acaba bem quando um efeito que termina leva outro junto, como o da Zefraath" do
    turns = Array.new(TIMES) { duel_after_zefraath }.map { |duel| duel.messages.count { |message| message.type == Duel::MessageParser::NEW_TURN } }

    assert_equal [ 1 ], turns.uniq
  end
end
