class PuzzleSession
  def initialize(cards, turn: 1, **options)
    @cards = cards
    @turn = turn
    @options = options
  end

  def turn_team = (@turn + 1) % 2

  def rehearse(team)
    Duel::Arena.open do
      puzzle = at_turn
      puzzle.hide_from(team)
      Duel::Arena.save
      yield puzzle, puzzle.messages
    end
  end

  def at_turn
    DuelPuzzle.new(@cards, **@options).start.tap do |puzzle|
      prompt = puzzle.next_prompt
      (@turn - 1).times do
        puzzle.choose(prompt, command: "end")
        prompt = puzzle.next_prompt
      end
    end
  end
end
