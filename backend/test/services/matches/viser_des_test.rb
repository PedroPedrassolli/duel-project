require "test_helper"

class Matches::ViserDesTest < ActiveSupport::TestCase
  VISER_DES = 56_043_446
  DARK_MAGICIAN = 46_986_414
  COUNTS = [ nil, { kind: "turn", value: 1, limit: 3 }, { kind: "turn", value: 2, limit: 3 }, nil ].freeze

  before { Duel::Engine.any_instance.expects(:record_error).never }

  def empty_match
    match = Match.create!(mode: "1x1", banlist: true, destiny_draw: false, seed: [ 1, 2, 3, 4 ], started_at: Time.current)
    2.times { |team| match.players.create!(team:, seat: team, deck: { main: [], extra: [] }) }
    match
  end

  def step(puzzle, choice)
    puzzle.choose(@prompt, choice)
    @prompt = puzzle.next_prompt
    @game.send(:log, Duel::Events.from(puzzle.messages))
  end

  def table(puzzle)
    hints = @match.hints.map(&:deep_symbolize_keys)
    Duel::View.new(puzzle, 0).to_h(turn: 1, turn_team: 0, phase: 0x04, prompt: nil, prompt_team: 0, hints:)[:sides]
  end

  def full_round(puzzle)
    loop do
      step(puzzle, @prompt[:type] == :select_idlecmd ? { command: "end" } : { indexes: [ 0 ] })
      break if @prompt.values_at(:type, :player) == [ :select_idlecmd, 0 ]
    end
  end

  it "conta três Fases de Apoio do dono, destrói o alvo na terceira e a contagem some da carta (report 21)" do
    @match = empty_match
    @game = Matches::Game.new(@match)
    puzzle = DuelPuzzle.new([ [ 0, VISER_DES, Duel::Query::HAND, 0, DuelPuzzle::FACE_DOWN_DEFENSE ],
                              [ 1, DARK_MAGICIAN, Duel::Query::MONSTERS, 0, DuelPuzzle::FACE_UP_ATTACK ] ]).start
    @game.instance_variable_get(:@session).define_singleton_method(:with_engine) { |&block| block.call(puzzle) }
    @prompt = puzzle.next_prompt
    step(puzzle, command: "summon", index: @prompt[:summonable].index { |card| card[:code] == VISER_DES })
    step(puzzle, indexes: [ 0 ])

    seen = Array.new(COUNTS.size) do |round|
      full_round(puzzle) unless round.zero?
      mine, theirs = table(puzzle)
      viser = mine[:monsters].compact.find { |card| card[:code] == VISER_DES }
      [ viser[:hint], viser[:links].present?, theirs[:monsters].compact.pluck(:code) ]
    end

    assert_equal COUNTS, seen.map(&:first)
    assert_equal [ [ true, [ DARK_MAGICIAN ] ] ] * 3 + [ [ false, [] ] ], seen.map { |round| round.drop(1) }
  end
end
