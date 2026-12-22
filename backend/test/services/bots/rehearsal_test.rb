require "test_helper"

class Bots::RehearsalTest < ActiveSupport::TestCase
  GEMINI_ELF = 69_140_098

  let(:deck) { { main: [ GEMINI_ELF ] * 40, extra: [] } }
  let(:session) { Duel::Session.new(id: "ensaio", seed: [ 1, 2, 3, 4 ], decks: [ deck, deck ], cache: Duel::EngineCache.new(4), destiny_draw: false) }
  let(:rehearsal) { Bots::Rehearsal.new(session:, team: 0, random: Random.new(1), codes: [ GEMINI_ELF ]) }

  before { session.start }

  def later(seconds) = Process.clock_gettime(Process::CLOCK_MONOTONIC) + seconds

  it "devolve as jogadas que deixam a mesa melhor, sem mexer no duelo de verdade" do
    steps = rehearsal.best_steps(deadline: later(60))

    assert_equal [ "summon" ], steps.filter_map { |step| step.choice[:command] }
    assert_empty session.responses
    assert_empty(session.with_engine { |engine| engine.query_location(0, Duel::Query::MONSTERS).compact })
  end

  it "com o tempo do turno esgotado, ensaia uma vez só" do
    session.expects(:rehearse).once.returns(Bots::Rehearsal::Result.new(score: 1, steps: []))

    assert_empty rehearsal.best_steps(deadline: later(-1))
  end

  it "para o ensaio quando a engine não aceita nenhuma resposta" do
    Bots::EagerPlayer.any_instance.stubs(:choose).returns({ command: "voar" })

    assert_empty rehearsal.best_steps(deadline: later(-1))
  end

  it "a pergunta guardada diz o lugar da carta do outro, nunca qual é" do
    mine = { code: 11, controller: 0, location: 2, sequence: 1 }
    theirs = { code: 22, controller: 1, location: 8, sequence: 3 }

    question = Bots::Rehearsal.question({ type: "select_card", cards: [ mine, theirs ] }, 0)
    assert_equal [ :select_card, [ 11, [ 1, 8, 3 ] ] ], [ question.first, question[1].compact.sole ]
  end
end
