require "test_helper"

class Decks::ReadyDecksTest < ActiveSupport::TestCase
  let(:ready) { Decks::ReadyDecks.new([ %w[Avian Burstinatrix Polymerization], %w[Avian Burstinatrix], %w[Polymerization Sangan], %w[Sangan] ]) }

  it "diz em quantos decks a carta aparece" do
    assert_equal [ 0.5, 0 ], [ ready.share("Avian"), ready.share("Kuriboh") ]
  end

  it "junta os decks dos personagens com os que a Konami vendeu" do
    assert_equal [ 91, 100 ], [ false, true ].map { |vrains| Decks::ReadyDecks.official(vrains).size }
    assert_operator Decks::ReadyDecks.for(nil).share("Polymerization"), :>, 0.1
    assert_operator Decks::ReadyDecks.for(nil).share("Junk Synchron"), :>, 0
  end

  it "os decks com cartas do VRAINS só contam para quem vê a época" do
    shares = [ false, true ].map do |open|
      VrainsEra.stubs(:open?).returns(open)
      Decks::ReadyDecks.for(nil).share("Backup Secretary")
    end

    assert_equal 0, shares.first
    assert_operator shares.last, :>, 0
  end
end
