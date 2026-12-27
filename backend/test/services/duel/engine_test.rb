require "test_helper"

class Duel::EngineTest < ActiveSupport::TestCase
  DECK = ([ 70781052, 91152256, 69140098, 14898066, 97590747, 11091375, 15025844, 13039848,
            43096270, 69247929, 12493482, 5053103, 49881766, 89631139, 46986414, 26202165,
            54652250, 71413901, 83011277, 74131780 ] * 2).freeze

  let(:seed) { [ 1, 2, 3, 4 ] }
  let(:decks) { [ { main: DECK }, { main: DECK.reverse, extra: [ 45231177 ] } ] }
  let(:no_chain) { [ -1 ].pack("l<") }

  subject { Duel::Engine.new(seed:, decks:) }

  after { subject.close }

  def play(engine, responses)
    messages = engine.start.advance
    responses.each do |response|
      engine.respond(response)
      messages += engine.advance
    end
    messages.map { |message| [ message.type, message.payload ] }
  end

  describe "#start e #advance" do
    it "chega à primeira pergunta sem erro de script" do
      prompt = Duel::MessageParser.prompt_name(subject.start.advance.last)
      assert_equal [ :select_chain, [] ], [ prompt, subject.errors ]
    end

    it "não termina o duelo na primeira pergunta" do
      subject.start.advance
      assert_not subject.finished?
    end
  end

  describe "determinismo (teste de contrato)" do
    let(:other) { Duel::Engine.new(seed:, decks:) }

    after { other.close }

    it "mesma semente, mesmos decks e mesmas respostas dão as mesmas mensagens" do
      assert_equal play(other, [ no_chain ]), play(subject, [ no_chain ])
    end
  end

  describe ".new" do
    it "aceita 2 decks (1x1) ou 4 (Tag), na ordem dos turnos" do
      assert_raises(ArgumentError) { Duel::Engine.new(seed:, decks: decks + [ { main: DECK } ]) }
    end
  end

  describe "quando algo falha ao começar" do
    it "avisa se a engine recusa o duelo" do
      Duel::Native.stubs(:create_duel).returns(3)
      assert_raises(Duel::Engine::Error) { subject.start }
    end

    it "avisa se falta um script base" do
      Duel::Engine.scripts.stubs(:read).returns(nil)
      assert_raises(Duel::Engine::Error) { subject.start }
    end

    it "avisa se a engine não carrega um script base" do
      Duel::Native.stubs(:load_script).returns(0)
      assert_raises(Duel::Engine::Error) { subject.start }
    end
  end

  describe "#close" do
    it "solta a memória do duelo uma vez só, mesmo fechando de novo" do
      Duel::Native.expects(:destroy_duel).once
      subject.start
      2.times { subject.close }
    end
  end

  describe "callbacks da engine" do
    it "o leitor de cartas não deixa exceção escapar para o C++" do
      Duel::Engine.cards.stubs(:fill).raises(RuntimeError, "falhou")
      assert_nil Duel::Engine::CARD_READER.call(nil, 123, Duel::Native::CardData.new.pointer)
    end

    it "o leitor de scripts responde 0 quando a leitura falha" do
      Duel::Engine.scripts.stubs(:read).raises(IOError, "disco")
      assert_equal 0, Duel::Engine::SCRIPT_READER.call(nil, nil, "c1.lua")
    end

    it "o leitor de scripts responde 0 para carta sem script" do
      assert_equal 0, Duel::Engine::SCRIPT_READER.call(nil, nil, "c46986414.lua")
    end

    it "erros de script ficam guardados no duelo que estava rodando" do
      Thread.current[:duel_engine] = subject
      Duel::Engine::LOG_HANDLER.call(nil, "linha 3: erro", Duel::Engine::LOG_ERROR)
      Duel::Engine::LOG_HANDLER.call(nil, "só um aviso", 2)
      assert_equal [ "linha 3: erro" ], subject.errors
    ensure
      Thread.current[:duel_engine] = nil
    end

    it "guarda no máximo #{Duel::Engine::MAX_ERRORS} erros" do
      25.times { subject.record_error("erro") }
      assert_equal Duel::Engine::MAX_ERRORS, subject.errors.size
    end
  end

  it "acha as cartas sem script, menos as Normais" do
    assert_equal [ 1 ], Duel::Engine.without_script([ 46986414, 55144522, 1 ])
  end

  it "carrega as cartas na engine de uma vez e devolve os erros dos scripts" do
    assert_equal [], Duel::Engine.load_errors(DECK)
  end

  describe "#hide_from" do
    let(:gemini_elf) { 69_140_098 }
    let(:mirror_force) { 44_095_762 }
    let(:duel) do
      cards = [ 0, 1 ].flat_map do |team|
        [ [ team, gemini_elf, Duel::Query::MONSTERS, 0, DuelPuzzle::FACE_UP_ATTACK ], [ team, gemini_elf, Duel::Query::MONSTERS, 1, DuelPuzzle::FACE_DOWN_DEFENSE ],
          [ team, mirror_force, Duel::Query::HAND, 0, DuelPuzzle::FACE_DOWN_DEFENSE ] ]
      end
      DuelPuzzle.new(cards).start.tap(&:next_prompt)
    end

    def codes(team, location) = duel.query_location(team, location).compact.pluck(:code)

    it "troca por um monstro comum o que o outro lado não mostrou: o virado e uma carta da mão" do
      mine = [ Duel::Query::MONSTERS, Duel::Query::HAND ].map { |location| codes(1, location) }
      duel.hide_from(1)
      hidden = duel.query_location(0, Duel::Query::MONSTERS).second

      assert_equal [ gemini_elf, Duel::Engine::STRANGER ], codes(0, Duel::Query::MONSTERS)
      assert_equal [ 1400, 1500, DuelPuzzle::FACE_DOWN_DEFENSE ], hidden.values_at(:atk, :def, :position)
      assert_equal 1, codes(0, Duel::Query::HAND).count(Duel::Engine::STRANGER)
      assert_equal mine, ([ Duel::Query::MONSTERS, Duel::Query::HAND ].map { |location| codes(1, location) })
      assert_empty duel.errors
    end
  end

  it "um passo demorado da engine não segura os outros pedidos do servidor" do
    slow = <<~LUA
      local effect = Effect.GlobalEffect()
      effect:SetType(EFFECT_TYPE_FIELD + EFFECT_TYPE_CONTINUOUS)
      effect:SetCode(EVENT_PHASE_START + PHASE_DRAW)
      effect:SetOperation(function() for _ = 1, 40000000 do end end)
      Duel.RegisterEffect(effect, 0)
    LUA
    duel = DuelPuzzle.new([]).start
    duel.send(:as_current) { duel.send(:load_script, slow, "slow.lua") }
    turns = 0
    other = Thread.new { loop { sleep 0.001; turns += 1 } }
    duel.next_prompt
    other.kill

    assert_operator turns, :>, 10
  end
end
