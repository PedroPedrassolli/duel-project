require "test_helper"

class Duel::XyzTest < ActiveSupport::TestCase
  UTOPIA = 84_013_237
  GEMINI_ELF = 69_140_098
  MZONE = Duel::Query::MONSTERS
  ATTACK = DuelPuzzle::FACE_UP_ATTACK

  before { Duel::Engine.any_instance.expects(:record_error).never }

  let(:duel) do
    cards = [ [ 0, GEMINI_ELF, MZONE, 0, ATTACK ], [ 0, GEMINI_ELF, MZONE, 2, ATTACK ], [ 0, UTOPIA, Duel::Query::EXTRA, 0, DuelPuzzle::FACE_DOWN_DEFENSE ] ]
    DuelPuzzle.new(cards).start
  end

  def summon
    idle = duel.next_prompt
    duel.choose(idle, command: "spsummon", index: idle[:spsummonable].index { |card| card[:code] == UTOPIA })
    messages = []
    loop do
      prompt = duel.next_prompt
      messages.concat(duel.messages)
      return messages if prompt[:type] == :select_idlecmd

      duel.choose(prompt, prompt[:type] == :select_position ? { position: 1 } : { index: 0 })
    end
  end

  it "os dois lados veem as cartas embaixo do Xyz e quando elas viram matéria" do
    messages = summon
    xyz = Duel::View.new(duel, 1).sides.first[:monsters].compact

    assert_equal [ [ UTOPIA, [ GEMINI_ELF, GEMINI_ELF ] ] ], xyz.map { |card| card.values_at(:code, :overlay) }
    attached = Duel::Events.from(messages).map { |event| Duel::Events.mask(event, 1) }
                           .select { |event| event[:type] == "move" && event[:to][:location].anybits?(Duel::Query::OVERLAY) }
    assert_equal [ GEMINI_ELF, GEMINI_ELF ], attached.pluck(:code)
    assert_equal [ 1, 1, nil ], Duel::Stats.new.update(messages).team(0).values_at("extra_summons", "xyz_summons", "synchro_summons")
  end

  it "na pergunta sobre a matéria do outro lado, a carta aparece em qualquer posição da pilha" do
    material = { code: GEMINI_ELF, controller: 0, location: MZONE | Duel::Query::OVERLAY, sequence: 0, position: 2 }
    prompt = { type: :select_card, player: 1, min: 1, max: 1, cards: [ material ] }
    view = Duel::View.new(duel, 1).to_h(turn: 1, turn_team: 0, phase: 0x04, prompt_team: 1, prompt:)

    assert_equal [ GEMINI_ELF ], view[:prompt][:cards].pluck(:code)
  end

  it "a escolha no Extra mostra as matérias que o Xyz pede" do
    card = Card.create!(engine_code: UTOPIA, name: "Number 39: Utopia", card_type: "Monster", monster_types: %w[Xyz Effect], text: "2 Level 4 monsters\nDetach 1.", text_pt: "2 monstros de Nível 4\nDesassocie 1.")

    assert_equal "2 monstros de Nível 4", Duel::Materials.for(UTOPIA)
    card.update!(monster_types: %w[Effect])
    assert_nil Duel::Materials.for(UTOPIA)
  end
end
