require "test_helper"

class Matches::TableChangesTest < ActiveSupport::TestCase
  CREATURE_SWAP = 31_036_355
  GROUND_COLLAPSE = 90_502_999
  SENET_SWITCH = 63_394_872
  MYSTICAL_SPACE_TYPHOON = 5_318_639
  DARK_MAGICIAN = 46_986_414
  BLUE_EYES = 89_631_139
  MIDDLE = 2

  before { Duel::Engine.any_instance.expects(:record_error).never }

  def hand(code) = [ 0, code, Duel::Query::HAND, 0, DuelPuzzle::FACE_DOWN_DEFENSE ]
  def spell(code) = [ 0, code, Duel::Query::SPELLS, 0, DuelPuzzle::FACE_UP_ATTACK ]
  def monster(team, code) = [ team, code, Duel::Query::MONSTERS, MIDDLE, DuelPuzzle::FACE_UP_ATTACK ]

  def duel(*cards)
    @match = Match.create!(mode: "1x1", banlist: true, destiny_draw: false, seed: [ 1, 2, 3, 4 ], started_at: Time.current)
    2.times { |team| @match.players.create!(team:, seat: team, deck: { main: [], extra: [] }) }
    @game = Matches::Game.new(@match)
    @puzzle = DuelPuzzle.new(cards).start
    follow
  end

  def follow
    prompt = @puzzle.next_prompt
    @game.send(:log, Duel::Events.from(@puzzle.messages))
    return prompt unless prompt[:type] == :select_chain

    @puzzle.choose(prompt, index: -1)
    follow
  end

  def activate(prompt, code)
    @puzzle.choose(prompt, command: "activate", index: prompt[:activatable].index { |item| item[:code] == code })
    prompt = follow
    while prompt[:type] == :select_card
      @puzzle.choose(prompt, indexes: [ 0 ])
      prompt = follow
    end
    prompt
  end

  def logged(type) = @match.events.map(&:deep_symbolize_keys).select { |event| event[:type] == type }
  def locked = Duel::View.new(@puzzle, 0).to_h(turn: 1, turn_team: 0, phase: 0x04, prompt: nil, prompt_team: nil, hints: @match.hints.map(&:symbolize_keys))[:sides].pluck(:locked)

  it "Creature Swap conta no histórico os dois monstros que trocaram de lugar (GXP-469)" do
    activate(duel(hand(CREATURE_SWAP), monster(0, DARK_MAGICIAN), monster(1, BLUE_EYES)), CREATURE_SWAP)

    assert_equal [ [ DARK_MAGICIAN, BLUE_EYES ] ], logged("swap").map { |event| event[:cards].pluck(:code) }
    assert_equal [ BLUE_EYES, DARK_MAGICIAN ], [ 0, 1 ].map { |team| @puzzle.query_location(team, Duel::Query::MONSTERS)[MIDDLE][:code] }
  end

  it "Senet Switch muda o monstro de zona, e o aviso vai junto (GXP-469)" do
    prompt = duel(spell(SENET_SWITCH), monster(0, DARK_MAGICIAN))
    note = { controller: 0, location: Duel::Query::MONSTERS, sequence: MIDDLE, kind: "race", value: 1 }
    @match.hints = [ note ]
    activate(prompt, SENET_SWITCH)
    @puzzle.choose({ type: :select_disfield }, places: [ 0, 4, MIDDLE + 1 ])
    follow

    assert_equal [ MIDDLE, MIDDLE + 1 ], logged("move").last.values_at(:from, :to).pluck(:sequence)
    assert_equal [ note.merge(sequence: MIDDLE + 1) ], @match.hints.map(&:symbolize_keys)
  end

  it "Ground Collapse trava uma zona de cada lado da mesa, e elas voltam quando a carta sai (GXP-469)" do
    zones = activate(duel(hand(GROUND_COLLAPSE), hand(MYSTICAL_SPACE_TYPHOON)), GROUND_COLLAPSE)
    @puzzle.choose(zones, places: [ 0, 4, 1, 1, 4, 3 ])
    prompt = follow
    assert_equal [ [ [ 4, 1 ] ], [ [ 4, 3 ] ] ], locked
    assert_empty logged("locked_zones")

    activate(prompt, MYSTICAL_SPACE_TYPHOON)
    assert_equal [ nil, nil ], locked
  end
end
