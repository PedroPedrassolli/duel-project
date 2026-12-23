require "test_helper"

class Decks::ReadyDecksTest < ActiveSupport::TestCase
  let(:ready) { Decks::ReadyDecks.new([ %w[Avian Burstinatrix Polymerization], %w[Avian Burstinatrix], %w[Polymerization Sangan], %w[Sangan] ]) }

  it "diz em quantos decks a carta aparece" do
    assert_equal [ 0.5, 0 ], [ ready.share("Avian"), ready.share("Kuriboh") ]
  end

  it "duas cartas são próximas quando andam nos mesmos decks" do
    assert_in_delta 1, ready.closeness("Avian", "Burstinatrix")
    assert_in_delta 0.5, ready.closeness("Avian", "Polymerization")
    assert_equal [ 0, 0 ], [ ready.closeness("Avian", "Sangan"), ready.closeness("Avian", "Kuriboh") ]
  end

  it "escolhe o deck da carta que o jogador mais consegue montar, ou o melhor de todos quando ela não está em nenhum" do
    assert_equal %w[Avian Burstinatrix Polymerization], ready.best_for(%w[Avian], worth: { "Polymerization" => 1 })
    assert_equal %w[Sangan], ready.best_for(%w[Kuriboh], worth: { "Sangan" => 2, "Polymerization" => -1 })
  end

  it "junta os decks dos personagens que o jogador vê com os que a Konami vendeu" do
    everyone, novice = Decks::ReadyDecks.for(User.new(role: "admin")), Decks::ReadyDecks.for(User.new)

    assert_operator Decks::ReadyDecks.official.size, :>, 80
    assert_operator novice.share("Polymerization"), :>, 0.1
    assert_operator everyone.share("Junk Synchron"), :>=, 0
  end
end
