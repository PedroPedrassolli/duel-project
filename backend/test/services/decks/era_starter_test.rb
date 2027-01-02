require "test_helper"

class Decks::EraStarterTest < ActiveSupport::TestCase
  include PoolCards
  include EraStarterCards

  STEPS = 3

  let(:user) { User.create!(email: "yusei@example.com", password: "duelista123", nickname: "Yusei", age_group: "18+") }
  let(:junk) { Decks::EraStarter.find("5ds") }

  before { load_era_starter_cards([ junk ]) }

  def copies = user.collection_cards.joins(:card).pluck("cards.name", :quantity).to_h
  def rows(deck) = deck.deck_cards.joins(:card).pluck("cards.name", :section, :quantity).group_by(&:second).transform_values { |list| list.to_h { |name, _, quantity| [ name, quantity ] } }

  it "entrega as cartas na coleção, como novas, e o deck montado com as três Destiny" do
    deck = junk.give_to(user)

    assert_equal [ "Sucata e Sincro", { "main" => junk.main, "extra" => junk.extra } ], [ deck.name, rows(deck) ]
    assert_equal junk.main.merge(junk.extra), copies
    assert_equal junk.destiny.sort, deck.deck_cards.where(destiny: true).joins(:card).pluck("cards.name").sort
    assert_equal [ nil ], user.collection_cards.distinct.pluck(:seen_at)
    assert_equal %w[5ds], user.starter_deck_receipts.pluck(:era)
  end

  it "soma com o que a conta já tem e não mexe nos decks, nas cartas vistas nem nas vitórias dela" do
    mine = user.decks.create!(name: "Meu deck")
    card = Card.find_by!(name: "Junk Synchron")
    mine.deck_cards.create!(card:, section: "main", quantity: 2)
    user.collection_cards.create!(card:, quantity: 2, obtained_at: 1.month.ago, seen_at: 1.month.ago)
    user.character_wins.create!(character: "yugi", wins: 4)
    before = [ mine.reload.attributes, mine.deck_cards.map(&:attributes), user.character_wins.map(&:attributes) ]

    junk.give_to(user)

    assert_equal before, [ mine.reload.attributes, mine.deck_cards.reload.map(&:attributes), user.character_wins.reload.map(&:attributes) ]
    assert_equal 5, copies["Junk Synchron"]
    assert user.collection_cards.find_by!(card:).seen_at
  end

  it "pedir de novo devolve o mesmo deck, sem repetir as cartas, e o deck apagado não volta" do
    deck = junk.give_to(user)
    before = copies

    assert_equal deck, junk.give_to(user)
    deck.destroy!
    assert_nil junk.give_to(user)
    assert_equal [ before, 0 ], [ copies, user.decks.count ]
  end

  it "com o limite de decks cheio, recusa sem gastar a entrega" do
    user.decks.insert_all!(Array.new(Deck::LIMIT_PER_USER) { |index| { name: "Deck #{index}" } })

    error = assert_raises(Decks::EraStarter::Refused) { junk.give_to(user) }
    assert_equal "Você chegou ao limite de 50 decks: apague um para receber este.", error.message
    assert_equal [ 0, {} ], [ user.starter_deck_receipts.count, copies ]
  end

  it "a lista traz os cinco de hoje, e o do VRAINS só com a época aberta" do
    assert_equal %w[dm gx 5ds zexal arcv], Decks::EraStarter.listing(user).pluck(:era)

    VrainsEra.stubs(:open?).returns(true)
    assert_equal %w[dm gx 5ds zexal arcv vrains], Decks::EraStarter.listing(user).pluck(:era)
  end

  it "a lista segue a ordem das épocas, com a capa e quais a conta já recebeu" do
    VrainsEra.stubs(:open?).returns(true)
    junk.give_to(user)
    listing = Decks::EraStarter.listing(user)

    assert_equal %w[dm gx 5ds zexal arcv vrains], listing.pluck(:era)
    assert_equal %w[5ds], listing.select { |starter| starter[:received] }.pluck(:era)
    assert_equal({ era: "5ds", name: "Sucata e Sincro", owner: "Yusei", mechanic: junk.mechanic, steps: junk.steps,
                   cover: Card.where(name: junk.cover).pluck(:name, :image_code).to_h.values_at(*junk.cover), received: true }, listing.third)
    assert_equal [ STEPS ], listing.map { |starter| starter[:steps].size }.uniq
  end
end

class Decks::EraStarterContentTest < ActiveSupport::TestCase
  include PoolCards
  include EraStarterCards

  ANOTHER_WAY = { "Elemental HERO Shining Flare Wingman" => "Elemental HERO Flame Wingman", "Road Warrior" => "Quickdraw Synchron",
                  "Nitro Warrior" => "Quickdraw Synchron", "Turbo Warrior" => "Quickdraw Synchron",
                  "Odd-Eyes Meteorburst Dragon" => "Odd-Eyes Absolute Dragon", "Odd-Eyes Vortex Dragon" => "Odd-Eyes Absolute Dragon" }.freeze

  let(:starters) { Decks::EraStarter.all }

  before { load_era_starter_cards }

  def traits(cards)
    @traits ||= Decks::Traits.of(Card.all.to_a).index_by(&:name)
    cards.to_h { |name, copies| [ @traits.fetch(name), copies ] }
  end

  def copies(starter, &) = traits(starter.main).sum { |card, amount| yield(card) ? amount : 0 }

  it "os cinco de hoje valem nas duas banlists, o do VRAINS vale com a época aberta, e a mesma conta pode receber todos" do
    user = User.create!(email: "yuma@example.com", password: "duelista123", nickname: "Yuma", age_group: "18+")
    Catalog::BanlistImport.new(CharacterCards::SEEDS).call
    decks = starters.to_h { |starter| [ starter.name, starter.give_to(user) ] }

    errors = -> { decks.transform_values { |deck| Decks::Validator.for(deck).errors } }

    assert_empty errors.call.except("Ciclone de Dados").reject { |_name, problems| problems.empty? }
    VrainsEra.stubs(:open?).returns(true)
    assert_empty errors.call.reject { |_name, problems| problems.empty? }
    assert_equal [ 40 ], starters.map { |starter| starter.main.values.sum }.uniq
    assert_equal 6, user.decks.count
  end

  it "nenhum tem carta de uma época depois da sua, e cada um tem cartas da própria época" do
    dm_cards = GameData::Pool.dm_cards(CharacterCards::SEEDS)
    newest = starters.to_h do |starter|
      names = starter.main.keys + starter.extra.keys
      eras = Card.where(name: names).pluck(:name, :era).map { |name, era| dm_cards.include?(name) ? "dm" : era }
      [ starter.era, Decks::Era.newest(eras) ]
    end

    assert_equal({ "dm" => "dm", "gx" => "gx", "5ds" => "5ds", "zexal" => "zexal", "arcv" => "arcv", "vrains" => "vrains" }, newest)
  end

  it "a capa e as Destiny são três cartas do próprio deck" do
    starters.each do |starter|
      assert_equal [ 3, [] ], [ starter.cover.uniq.size, starter.cover - starter.main.keys - starter.extra.keys ], starter.name
      assert_equal [ 3, [] ], [ starter.destiny.uniq.size, starter.destiny - starter.main.keys ], starter.name
    end
  end

  it "toda carta do Extra Deck sai com as cartas do próprio deck" do
    starters.each do |starter|
      picks = Decks::ExtraPicks.new(traits(starter.main))
      alone = traits(starter.extra).keys.reject { |card| picks.possible?(card) }.map(&:name)

      assert_empty alone - ANOTHER_WAY.keys, starter.name
      assert_empty ANOTHER_WAY.values_at(*alone) - starter.main.keys - starter.extra.keys, starter.name
    end
  end

  it "cada um tem cópias de sobra da mecânica que ensina" do
    dm, gx, synchro, xyz, pendulum, link = starters

    assert_operator copies(dm, &:tribute?), :>=, 5
    assert_operator copies(gx, &:fusion_spell?), :>=, 4
    assert_operator copies(synchro, &:tuner?), :>=, 7
    assert_operator copies(xyz) { |card| card.level == 4 }, :>=, 14
    assert_operator copies(pendulum) { |card| card.scale&.low? }, :>=, 4
    assert_operator copies(pendulum) { |card| card.scale && !card.scale.low? }, :>=, 4
    assert_operator copies(link) { |card| card.race == "Cyberse" && !card.tribute? }, :>=, 18
  end
end

class Decks::EraStarterConcurrencyTest < ActiveSupport::TestCase
  include PoolCards
  include EraStarterCards

  self.use_transactional_tests = false

  it "dois toques, ou duas abas, ao mesmo tempo entregam um deck só" do
    starter = Decks::EraStarter.find("5ds")
    before = Card.ids
    load_era_starter_cards([ starter ])
    user = User.create!(email: "crow@example.com", password: "duelista123", nickname: "Crow", age_group: "18+")
    line = Queue.new
    taps = Array.new(4) do
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          line.pop
          starter.give_to(User.find(user.id)).id
        end
      end
    end
    taps.size.times { line << true }
    received = taps.map(&:value)

    assert_equal [ user.decks.sole.id ], received.uniq
    assert_equal starter.main.merge(starter.extra), user.collection_cards.joins(:card).pluck("cards.name", :quantity).to_h
    assert_equal %w[5ds], user.starter_deck_receipts.pluck(:era)
  ensure
    user&.destroy!
    Card.where.not(id: before).delete_all
  end
end
