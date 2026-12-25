require "test_helper"

class Decks::WishTest < ActiveSupport::TestCase
  def traits(name, types: %w[Effect], **card) = Decks::Traits.new(Card.new(name:, card_type: "Monster", monster_types: types, **card), [])
  def requests(*texts) = texts.map { |text| Decks::Request.new(text) }
  def wish(*choices, **) = Decks::Wish.new(choices, owner: nil, **)

  let(:warrior) { traits("Guerreiro", race: "Warrior") }
  let(:dragon) { traits("Dragão", race: "Dragon") }

  it "só tem chance quando tudo o que a escolha pede está no deck" do
    both = wish(requests("1 Warrior monster", "1 Dragon monster"))
    both.add(warrior, 3)
    alone = both.chance
    both.add(dragon, 3)

    assert_equal 0, alone
    assert_in_delta 0.25, both.chance, 0.01
  end

  it "vale a melhor das escolhas, e sair do deck desfaz o que a carta trouxe" do
    either = wish(requests("1 Warrior monster"), requests("1 Dragon monster"))
    either.add(warrior, 1)
    either.add(dragon, 3)
    best = either.chance
    either.add(dragon, -3)

    assert_equal [ 0.5, 0.2 ], [ best, either.chance ].map { |chance| chance.round(1) }
  end

  it "diz quanto mais uma cópia ajuda, e quem não atende não ajuda" do
    one = wish(requests("1 Warrior monster"))

    assert_in_delta 0.2, one.gain(warrior)
    assert_equal 0, one.gain(dragon)
  end

  it "a dona do pedido não atende a si mesma, e o pedido fácil só precisa de três cópias" do
    easy = requests("1 Warrior monster")
    own = Decks::Wish.new([ easy ], owner: warrior)
    [ own, found = wish(easy, easy:) ].each { |one| one.add(warrior, 3) }

    assert_equal [ 0, 1 ], [ own.chance, found.chance ]
  end

  it "quem pede monstro do Extra Deck depende de o deck conseguir invocá-lo" do
    synchro = traits("Sincro", types: %w[Synchro Effect])
    summon = Decks::Plan.new([ requests("1 Warrior monster") ], owner: nil)
    helper = wish(requests("1 Synchro Monster"), extras: { synchro => summon })
    chances = [ 0, 1, 2 ].map do |copies|
      summon.add(warrior, copies)
      helper.chance.round(1)
    end

    assert_equal [ 0, 0.7, 1 ], chances
  end

  it "o plano cresce mais nas primeiras cópias do que o pedido comum" do
    plan, plain = [ Decks::Plan, Decks::Wish ].map { |kind| kind.new([ requests("1 Warrior monster") ], owner: nil) }

    assert_operator plan.gain(warrior), :>, plain.gain(warrior)
  end
end
