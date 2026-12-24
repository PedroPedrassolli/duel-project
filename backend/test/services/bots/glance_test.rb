require "test_helper"

class Bots::GlanceTest < ActiveSupport::TestCase
  GEMINI_ELF = 69_140_098
  MIRROR_FORCE = 44_095_762
  UP = DuelPuzzle::FACE_UP_ATTACK
  DOWN = DuelPuzzle::FACE_DOWN_DEFENSE

  let(:engine) do
    fields = [ 0, 1 ].flat_map do |team|
      [ [ team, GEMINI_ELF, Duel::Query::MONSTERS, 0, UP ], [ team, GEMINI_ELF, Duel::Query::MONSTERS, 1, DOWN ], [ team, MIRROR_FORCE, Duel::Query::SPELLS, 2, DOWN ] ]
    end
    DuelPuzzle.new(fields).start.tap(&:next_prompt)
  end

  def view(team, prompt: { type: :select_idlecmd }, events: []) = Bots::Glance.view(engine, team, turn: 1, turn_team: 0, phase: "main1", prompt:, events:)

  it "mostra a mesa do jeito que o jogador vê: a carta virada do outro não diz qual é" do
    mine, theirs = view(1)[:sides].rotate(1)

    assert_equal [ [ GEMINI_ELF, 1900, false ], [ GEMINI_ELF, 1900, true ] ], mine[:monsters].compact.map { |card| card.values_at(:code, :atk, :face_down) }
    assert_equal [ GEMINI_ELF, 1900, false ], theirs[:monsters].first.values_at(:code, :atk, :face_down)
    assert_equal [ { face_down: true, defense: true } ] * 2, [ theirs[:monsters].second, theirs[:spells].third ]
    assert_equal [ MIRROR_FORCE, 8000 ], [ mine[:spells].third[:code], theirs[:lp] ]
  end

  it "esconde também na pergunta e nos acontecimentos" do
    card = ->(controller, location, position) { { code: 9, controller:, location:, position: } }
    cards = [ card.call(0, 4, 8), card.call(1, 4, 1), card.call(1, 4, 8), card.call(1, 2, 0), card.call(1, 0x84, 0), card.call(1, 0x10, 0) ]
    draw = { type: "draw", team: 1, codes: [ 9 ] }
    table = view(0, prompt: { type: :select_card, min: 1, cards: }, events: [ draw ])

    assert_equal [ 9, 9, 0, 0, 9, 9 ], table[:prompt][:cards].pluck(:code)
    assert_equal [ 1, [ { type: "draw", team: 1, count: 1 } ] ], [ table[:prompt][:min], table[:events] ]
  end

  it "o computador recebe a mesma mesa que a tela do jogador recebe" do
    screen = Duel::View.new(engine, 0).to_h(turn: 1, turn_team: 0, phase: 0x04, prompt: nil, prompt_team: nil)

    assert_equal screen.values_at(:turn, :turn_team, :phase), view(0).values_at(:turn, :turn_team, :phase)
    keys = %i[face_down defense code atk def]
    assert_equal screen[:sides].map { |side| side[:monsters].map { |card| card&.slice(*keys) } }, view(0)[:sides].pluck(:monsters)
    assert_equal screen[:sides].pluck(:lp), view(0)[:sides].pluck(:lp)
  end
end
