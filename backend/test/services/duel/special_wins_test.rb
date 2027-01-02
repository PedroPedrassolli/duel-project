require "test_helper"

class Duel::SpecialWinsTest < ActiveSupport::TestCase
  HAND = Duel::Query::HAND
  MZONE = Duel::Query::MONSTERS
  UP = DuelPuzzle::FACE_UP_ATTACK
  DOWN = DuelPuzzle::FACE_DOWN_DEFENSE
  LIMBS = [ 8_124_921, 44_519_536, 70_903_634, 7_902_349 ].freeze
  TRUE_EXODIA = 37_984_331
  EXODIA_DEFENDER = 5_008_836
  GEMINI_ELF = 69_140_098
  SUMMONED_SKULL = 70_781_052

  before { Duel::Engine.any_instance.expects(:record_error).never }

  def win_of(puzzle)
    message = puzzle.messages.find { |item| item.type == Duel::MessageParser::WIN }
    Duel::MessageParser.win(message) if message
  end

  [ 0, 1 ].each do |owner|
    it "a True Exodia dá a vitória a quem não a controla: com ela no campo do #{owner}, vence o #{1 - owner}" do
      cards = [ TRUE_EXODIA, *LIMBS ].each_with_index.map { |code, zone| [ owner, code, MZONE, zone, UP ] }
      puzzle = DuelPuzzle.new(cards).start
      puzzle.next_prompt

      assert_equal({ player: 1 - owner, reason: 0x21 }, win_of(puzzle).slice(:player, :reason))
    end
  end

  it "a Exodia, the Legendary Defender vence ao destruir um Demônio das Trevas, invocada com cinco Tributos" do
    cards = Array.new(5) { |zone| [ 0, GEMINI_ELF, MZONE, zone, UP ] } + [ [ 0, EXODIA_DEFENDER, HAND, 0, DOWN ], [ 1, SUMMONED_SKULL, MZONE, 2, UP ] ]
    puzzle = DuelPuzzle.new(cards).start
    prompt = puzzle.next_prompt
    puzzle.choose(prompt, command: "summon", index: prompt[:summonable].pluck(:code).index(EXODIA_DEFENDER))
    until win_of(puzzle)
      prompt = puzzle.next_prompt
      puzzle.choose(prompt, answer(prompt))
    end

    assert_equal({ player: 0, reason: 0x1f }, win_of(puzzle).slice(:player, :reason))
  end

  def answer(prompt)
    case prompt[:type]
    when :select_option then { index: 1 }
    when :select_unselect_card then { index: prompt[:finishable] ? -1 : 0 }
    when :select_tribute then { indexes: (0...5).to_a }
    when :select_idlecmd then { command: prompt[:to_bp] ? "battle" : "end" }
    when :select_battlecmd then prompt[:attackable].any? ? { command: "attack", index: 0 } : { command: "end" }
    when :select_card then { indexes: [ 0 ] }
    when :select_chain then { index: -1 }
    end
  end
end
