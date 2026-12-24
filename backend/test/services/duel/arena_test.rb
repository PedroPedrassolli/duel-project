require "test_helper"

class Duel::ArenaTest < ActiveSupport::TestCase
  let(:recording) { Duel::HealthCheck.recording }
  let(:responses) { recording[:responses].map { |hex| [ hex ].pack("H*") } }
  let(:half) { responses.size / 2 }

  def engine = Duel::Engine.new(seed: recording[:seed], decks: recording[:decks]).start.tap(&:advance)

  def play(engine, responses)
    responses.map do |response|
      engine.respond(response)
      engine.advance.map { |message| [ message.type, message.payload ] }
    end
  end

  def messages_of(responses)
    live = engine
    play(live, responses)
  ensure
    live.close
  end

  it "volta ao ponto guardado quantas vezes quiser, e a engine responde igual" do
    expected = messages_of(responses)

    Duel::Arena.open do
      live = engine
      assert_equal expected.first(half), play(live, responses.first(half))
      Duel::Arena.save
      3.times do
        Duel::Arena.rewind
        assert_equal expected.drop(half), play(live, responses.drop(half))
      end
    end
  end

  it "não mexe nos duelos da memória normal, nem nos de outra thread" do
    expected = messages_of(responses)
    outside = engine
    first = play(outside, responses.first(half))
    ready = Queue.new
    finish = Queue.new
    rehearsal = Thread.new do
      Duel::Arena.open do
        live = engine
        Duel::Arena.save
        ready << true
        finish.pop
        Duel::Arena.rewind
        play(live, responses)
      end
    end
    ready.pop
    rest = play(outside, responses.drop(half))
    outside.close
    finish << true

    assert_equal [ expected, expected ], [ first + rest, rehearsal.value ]
  end

  it "fecha mesmo quando o ensaio quebra, e não abre outra por cima" do
    assert_raises(Duel::Arena::Unavailable) { Duel::Arena.open { Duel::Arena.open { flunk } } }
    refute Duel::Arena.open?
    assert_equal :ok, (Duel::Arena.open { :ok })
  end

  it "não deixa finalizador para o duelo do ensaio, que some junto com a memória" do
    ObjectSpace.expects(:define_finalizer).never

    Duel::Arena.open { engine }
  end
end
