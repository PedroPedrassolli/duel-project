require "test_helper"

class Bots::PlannerTest < ActiveSupport::TestCase
  GEMINI_ELF = 69_140_098
  DARK_CORE = 70_231_910
  MIRROR_FORCE = 44_095_762
  MONSTERS = Duel::Query::MONSTERS

  let(:decks) { [ { main: [ GEMINI_ELF, DARK_CORE ] * 20, extra: [] }, { main: [ GEMINI_ELF ] * 40, extra: [] } ] }
  let(:session) { Duel::Session.new(id: "ensaio", seed: [ 1, 2, 3, 4 ], decks:, cache: Duel::EngineCache.new(4), destiny_draw: false) }
  let(:options) { { team: 0, skill: 3, random: Random.new(1), codes: decks[0][:main] } }

  def first_turn(bot)
    messages = session.start
    30.times do
      break if messages.any? { |message| message.type == Duel::MessageParser::NEW_TURN && message.payload.getbyte(0) == 1 }

      prompt = Duel::MessageParser.prompt(messages.last)
      phase = messages.reverse.find { |message| message.type == Duel::MessageParser::NEW_PHASE }&.payload&.unpack1("S<")
      @phase = phase || @phase
      choice = prompt[:type] == :select_chain ? { index: -1 } : bot.choose(view(prompt))
      messages = session.respond(Duel::ResponseEncoder.encode(prompt[:type], choice))
    end
    session.with_engine { |engine| engine.query_location(0, MONSTERS).compact.pluck(:code) }
  end

  def view(prompt)
    session.with_engine { |engine| Duel::View.new(engine, 0).to_h(turn: 1, turn_team: 0, phase: @phase, prompt:, prompt_team: 0) }
  end

  it "o computador de hoje bane o próprio monstro com a Dark Core" do
    assert_empty first_turn(Bots::Player.new(**options))
  end

  it "ensaiando o turno, invoca e termina com o monstro na mesa" do
    planner = Bots::Planner.new(session:, **options)
    planner.stubs(:normal_summon).raises("a invocação vem do ensaio, não da regra de hoje")

    assert_equal [ GEMINI_ELF ], first_turn(planner)
  end

  describe "quando o ensaio não acha jogada melhor" do
    let(:decks) { [ { main: [ GEMINI_ELF, MIRROR_FORCE ] * 20, extra: [] }, { main: [ GEMINI_ELF ] * 40, extra: [] } ] }

    it "invoca, baixa a armadilha e encerra o turno" do
      planner = Bots::Planner.new(session:, **options)
      planner.stubs(:rehearse).returns([])

      assert_equal [ GEMINI_ELF ], first_turn(planner)
      assert_equal [ MIRROR_FORCE ], session.with_engine { |engine| engine.query_location(0, Duel::Query::SPELLS).compact.pluck(:code) }.uniq
    end
  end

  def idle(code, **view) = { turn: 1, turn_team: 0, phase: "main1", prompt: { type: :select_idlecmd, summonable: [ { code:, controller: 0 } ] }, **view }

  def step(code, choice) = Bots::Rehearsal::Step.new(question: Bots::Rehearsal.question(idle(code)[:prompt], 0), choice:)

  it "segue as jogadas do ensaio na ordem, pulando a pergunta que não veio" do
    Bots::Player.any_instance.stubs(:choose).returns(:regra_de_hoje)
    Bots::Rehearsal.any_instance.stubs(:best_steps).returns([ step(1, :a), step(2, :b), step(3, :c), step(4, :d) ], [])
    planner = Bots::Planner.new(session:, **options)

    assert_equal %i[a b d regra_de_hoje], [ 1, 2, 4, 5 ].map { |code| planner.choose(idle(code)) }
  end

  it "ensaia até 4 vezes por turno, com 3 segundos para o turno, e volta a ensaiar no turno seguinte" do
    Bots::Player.any_instance.stubs(:choose).returns(:regra_de_hoje)
    now = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    Bots::Rehearsal.any_instance.expects(:best_steps).with { |deadline:| deadline.between?(now + 3, now + 4) }.times(5).returns([ step(1, :a) ])
    planner = Bots::Planner.new(session:, **options)

    assert_equal %i[a a a a regra_de_hoje regra_de_hoje a], [ 1, 1, 1, 1, 1, 1, 3 ].map { |turn| planner.choose(idle(1, turn:)) }
  end

  it "não ensaia no turno do outro nem fora da Fase Principal 1" do
    Bots::Player.any_instance.stubs(:choose).returns(:regra_de_hoje)
    Bots::Rehearsal.any_instance.expects(:best_steps).never
    planner = Bots::Planner.new(session:, **options)

    assert_equal %i[regra_de_hoje] * 2, [ { turn_team: 1 }, { phase: "main2" } ].map { |view| planner.choose(idle(1, **view)) }
  end

  it "se o ensaio quebra, avisa no log e joga como o de hoje, sem parar o duelo" do
    Bots::Rehearsal.any_instance.stubs(:best_steps).raises(RuntimeError, "quebrou")
    Rails.logger.expects(:error).with("O ensaio do computador falhou: RuntimeError: quebrou").at_least_once

    assert_equal [ GEMINI_ELF ], first_turn(Bots::Planner.new(session:, **options))
  end

  it "depois de muitas jogadas no mesmo turno, encerra" do
    planner = Bots::Planner.new(session:, **options)
    planner.stubs(:rehearse).returns([])
    prompt = Duel::MessageParser.prompt(session.start.last)
    until prompt[:type] == :select_idlecmd
      prompt = Duel::MessageParser.prompt(session.respond(Duel::ResponseEncoder.encode(prompt[:type], { index: -1 })).last)
    end
    @phase = 0x04
    idle = view(prompt)
    choices = Array.new(17) { planner.choose(idle)[:command] }

    assert_equal [ "summon", "end" ], [ choices.first, choices.last ]
  end
end
