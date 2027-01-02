require "test_helper"

class Duel::DeclareCardTest < ActiveSupport::TestCase
  KURIBOH = 40_640_057
  TOKEN = 73_915_052
  CROSSOUT_DESIGNATOR = 65_681_983

  def declare(code)
    cards = [ [ 0, CROSSOUT_DESIGNATOR, Duel::Query::HAND, 0, DuelPuzzle::FACE_DOWN_DEFENSE ] ]
    puzzle = DuelPuzzle.new(cards, decks: Array.new(2) { { main: [ KURIBOH ] * 40, extra: [] } }).start
    prompt = puzzle.next_prompt
    until prompt[:type] == :announce_card
      puzzle.choose(prompt, { index: 0 })
      prompt = puzzle.next_prompt
    end
    puzzle.choose(prompt, { code: })
    puzzle.next_prompt
    [ Duel::Declarable.new(prompt[:opcodes]).allows?(Duel::Engine.cards.find(code)), puzzle.messages.map(&:type).exclude?(Duel::MessageParser::RETRY) ]
  end

  it "a mesa aceita o nome que o jogo deixa declarar e recusa o que ele não deixa" do
    assert_equal [ [ true, true ], [ false, false ] ], [ KURIBOH, TOKEN ].map { |code| declare(code) }
  end
end
