require "test_helper"

class Decks::StarterDeckTest < ActiveSupport::TestCase
  include StarterDeckCards
  include PoolCards
  include EraStarterCards

  let(:user) { User.create!(email: "jaden@example.com", password: "duelista123", nickname: "JadenYuki", age_group: "13-17") }

  before { load_starter_deck_cards }

  it "dá as cartas e o deck montado e válido, com 3 Destiny; as do Side vão só para a coleção" do
    travel_to Time.zone.local(2026, 11, 8, 12) do
      Decks::StarterDeck.give_to(user)
    end

    deck = user.decks.sole
    _(deck.name).must_equal "Deck inicial"
    _(deck.deck_cards.where(section: "main").sum(:quantity)).must_equal 40
    _(deck.deck_cards.where.not(section: "main").count).must_equal 0
    _(deck.deck_cards.where(destiny: true).count).must_equal 3
    _(user.collection_cards.sum(:quantity)).must_equal 55
    _(user.collection_cards.pluck(:obtained_at).uniq).must_equal [ Time.zone.local(2026, 11, 8, 12) ]
    _(user.collection_cards.pluck(:seen_at).uniq).must_equal [ Time.zone.local(2026, 11, 8, 12) ]
    _(Decks::Validator.for(deck).errors).must_be_empty
  end

  it "com a era DM fechada ou só para admins, a conta nova recebe o deck de hoje; aberta para todos, o do DM, já visto" do
    load_era_starter_cards([ Decks::EraStarter.find("dm") ])
    given = %w[off admins everyone].map do |access|
      open_dm_era(access)
      user = User.create!(email: "#{access}@example.com", password: "duelista123", nickname: "Conta_#{access}", age_group: "18+")
      Decks::StarterDeck.give_to(user)
      [ user.decks.sole.name, user.starter_deck_receipts.pluck(:era), user.collection_cards.where(seen_at: nil).count ]
    end

    _(given).must_equal [ [ "Deck inicial", [], 0 ], [ "Deck inicial", [], 0 ], [ "Mago e Cavaleiro", %w[dm], 0 ] ]
  end

  it "avisa da carta do deck inicial que não está no banco" do
    Card.find_by!(name: "D.D. Assailant").destroy

    error = _ { Decks::StarterDeck.give_to(user) }.must_raise RuntimeError
    _(error.message).must_equal "Carta do deck inicial fora do banco: D.D. Assailant"
  end
end
