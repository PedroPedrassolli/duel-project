require "test_helper"

class Matches::ControlNoteTest < ActiveSupport::TestCase
  CHANGE_OF_HEART = 4_031_928
  SNATCH_STEAL = 45_986_603
  MUTANT_MINDMASTER = 11_508_758
  BAGWORM = 7_914_843
  AUSSA = 37_970_940
  DARK_MAGICIAN = 46_986_414

  before { Duel::Engine.any_instance.expects(:record_error).never }

  def empty_match
    match = Match.create!(mode: "1x1", banlist: true, destiny_draw: false, seed: [ 1, 2, 3, 4 ], started_at: Time.current)
    2.times { |team| match.players.create!(team:, seat: team, deck: { main: [], extra: [] }) }
    match
  end

  def take_with(card)
    puzzle = DuelPuzzle.new([ [ 0, card, Duel::Query::HAND, 0, DuelPuzzle::FACE_DOWN_DEFENSE ],
                              [ 1, DARK_MAGICIAN, Duel::Query::MONSTERS, 0, DuelPuzzle::FACE_UP_ATTACK ] ]).start
    idle = puzzle.next_prompt
    puzzle.choose(idle, command: "activate", index: idle[:activatable].index { |item| item[:code] == card })
    batches = []
    prompt = puzzle.next_prompt
    batches << Duel::Events.from(puzzle.messages)
    puzzle.choose(prompt, indexes: [ 0 ]) if prompt[:type] == :select_card
    prompt = puzzle.next_prompt
    batches << Duel::Events.from(puzzle.messages)
    [ puzzle, prompt, batches ]
  end

  def notes(match) = match.hints.map { |hint| hint.symbolize_keys.values_at(:controller, :location, :sequence, :kind, :value, :until) }

  it "o servidor lê no script até quando a carta tomada fica (GXP-322)" do
    assert_equal "end_phase", Duel::ControlRule.for(CHANGE_OF_HEART)
    assert_equal "while_source", Duel::ControlRule.for(SNATCH_STEAL)
    assert_equal "battle_end", Duel::ControlRule.for(MUTANT_MINDMASTER)
    assert_equal "next_end_phase", Duel::ControlRule.for(BAGWORM)
    assert_equal "while_source", Duel::ControlRule.for(AUSSA)
    assert_nil Duel::ControlRule.for(DARK_MAGICIAN)
  end

  [ [ CHANGE_OF_HEART, "end_phase" ], [ SNATCH_STEAL, "while_source" ] ].each do |card, rule|
    it "#{card} deixa o aviso na carta tomada, e ele some quando a carta volta (GXP-322)" do
      match = empty_match
      game = Matches::Game.new(match)
      puzzle, prompt, batches = take_with(card)
      batches.each { |events| game.send(:log, events) }
      taken = notes(match).find { |note| note[3] == "control" }
      assert_equal [ 0, Duel::Query::MONSTERS, card, rule ], taken.values_at(0, 1, 4, 5)
      assert_not match.events.any? { |event| event["type"] == "chain_solving" }

      next unless rule == "end_phase"

      puzzle.choose(prompt, command: "end")
      puzzle.next_prompt
      game.send(:log, Duel::Events.from(puzzle.messages))
      assert_empty notes(match)
    end
  end

  it "a View mostra o aviso só enquanto a carta está com quem não é o dono (GXP-322)" do
    cards = { [ 0, Duel::Query::MONSTERS ] => [ { code: DARK_MAGICIAN, position: 0x1, atk: 2500, def: 2100, owner: 1 },
                                                { code: DARK_MAGICIAN, position: 0x1, atk: 2500, def: 2100, owner: 0 } ] }
    fake = Object.new
    fake.define_singleton_method(:deck_reversed) { false }
    fake.define_singleton_method(:pendulum?) { false }
    fake.define_singleton_method(:links?) { false }
    fake.define_singleton_method(:monster_zones) { 5 }
    fake.define_singleton_method(:query_field) { [ { lp: 8000, deck: 30, extra: 0 }, { lp: 8000, deck: 30, extra: 0 } ] }
    fake.define_singleton_method(:query_location) { |team, location| cards.fetch([ team, location ], []) }
    hints = [ { controller: 0, location: 4, sequence: 0, kind: "control", value: CHANGE_OF_HEART, until: "end_phase" },
              { controller: 0, location: 4, sequence: 0, kind: "turn", value: 1 },
              { controller: 0, location: 4, sequence: 1, kind: "control", value: CHANGE_OF_HEART, until: "end_phase" } ]
    state = { turn: 1, turn_team: 0, phase: 0x04, prompt_team: nil }

    monsters = Duel::View.new(fake, 0).to_h(**state, prompt: nil, hints:)[:sides].first[:monsters]
    assert_equal({ source: CHANGE_OF_HEART, until: "end_phase" }, monsters[0][:control])
    assert_equal({ kind: "turn", value: 1 }, monsters[0][:hint])
    assert_nil monsters[1][:control]
  end
end
