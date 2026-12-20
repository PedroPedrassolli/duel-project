require "test_helper"

class Duel::TurnLimitsTest < ActiveSupport::TestCase
  SWORDS = 72_302_403
  DARK_MAGICIAN = 46_986_414

  it "cada carta da tabela conta turnos no script e chega no total da tabela" do
    library = Duel::ScriptLibrary.default
    Duel::TurnLimits::BY_CODE.each do |code, limit|
      script = library.read("c#{code}.lua").to_s
      assert_includes script, "SetTurnCounter", "c#{code} devia contar turnos"
      ends = /(ct|GetTurnCounter\(\))\s*[=>]=\s*(#{limit}|#{limit - 1})\b/
      assert script.match?(ends), "c#{code} devia acabar em #{limit} turnos"
    end
  end

  it "carta fora da tabela não tem total" do
    assert_nil Duel::TurnLimits.for(DARK_MAGICIAN)
    assert_equal 3, Duel::TurnLimits.for(SWORDS)
  end

  it "as Espadas da Luz Reveladora contam os turnos do oponente na engine de verdade" do
    puzzle = DuelPuzzle.new([ [ 0, SWORDS, Duel::Query::HAND, 0, DuelPuzzle::FACE_DOWN_DEFENSE ],
                              [ 1, DARK_MAGICIAN, Duel::Query::MONSTERS, 0, DuelPuzzle::FACE_UP_ATTACK ] ]).start
    idle = puzzle.next_prompt
    puzzle.choose(idle, command: "activate", index: idle[:activatable].index { |card| card[:code] == SWORDS })
    counts = []
    6.times do
      prompt = puzzle.next_prompt
      counts.concat(Duel::Events.from(puzzle.messages).select { |event| event[:type] == "hint" }.map { |event| event[:value] })
      break unless %i[select_idlecmd select_battlecmd].include?(prompt[:type])

      puzzle.choose(prompt, command: "end")
    end
    assert_equal [ 0, 1 ], counts.first(2)
  end
end
