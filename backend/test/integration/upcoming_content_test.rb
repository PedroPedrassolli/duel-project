require "test_helper"

class UpcomingContentTest < ActionDispatch::IntegrationTest
  include CatalogFixture

  SECRET = /Escondid|99000[1-4]|"era"/
  CODE = 990_001
  OWN_DUELS = %w[matches#show matches#replay rooms#show].freeze
  PAGES = {
    "cards#index" => -> { api_cards_path }, "cards#details" => -> { details_api_cards_path },
    "cards#show" => -> { api_card_path(card) }, "packs#index" => -> { api_packs_path }, "banlists#index" => -> { api_banlists_path },
    "sessions#show" => -> { api_session_path }, "me#export" => -> { export_api_me_path }, "me#profile" => -> { profile_api_me_path },
    "me#dp" => -> { dp_api_me_path }, "collections#show" => -> { api_collection_path }, "challenges#index" => -> { api_challenges_path },
    "shop#show" => -> { api_shop_path }, "shop#converter" => -> { converter_api_shop_path },
    "shop#converter_group" => -> { converter_group_api_shop_path(10, era: "arcv") }, "missions#index" => -> { api_missions_path },
    "daily_missions#index" => -> { api_daily_missions_path }, "characters#index" => -> { api_characters_path },
    "characters/recipes#index" => -> { recipes_api_characters_path }, "characters/recipes#show" => -> { api_recipe_path(old_character.id) },
    "matches#index" => -> { api_matches_path },
    "rooms#index" => -> { api_rooms_path }, "decks#index" => -> { api_decks_path }, "decks#show" => -> { api_deck_path(deck) },
    "decks#export" => -> { export_api_deck_path(deck, format: "ydk") }
  }.freeze
  SHOWN_WHEN_OPEN = %w[cards#index cards#details cards#show packs#index banlists#index me#profile collections#show shop#show shop#converter_group characters#index characters/recipes#show].freeze

  let(:player) { User.create!(email: "jaden@example.com", password: "duelista123", nickname: "Jaden", age_group: "18+") }
  let(:admin) { User.create!(email: "crowler@example.com", password: "duelista123", nickname: "Crowler", age_group: "18+", role: "admin") }
  let(:deck) { player.decks.create!(name: "Heróis") }
  let(:card) do
    Card.create!(id: 990_002, engine_code: CODE, name: "Escondida Dragon", name_pt: "Carta Escondida", text: "Escondida", card_type: "Monster",
                 image_code: CODE, source_page: 990_004, era: "arcv", scale: 4, pendulum_text: "Escala escondida", upcoming: true)
  end
  let(:pack) { Pack.create!(id: 990_003, name: "Pacote Escondido", position: 99, price: 1, cards_per_pack: 5, availability: { "regra" => "sempre" }, source_revision: 1, upcoming: true) }
  let(:old_card) { Card.find_by!(name: "Trap Hole") }
  let(:old_character) do
    deck = Characters::Roster.all.first.deck.with(main: { old_card.name => 3 }, extra: {})
    Characters::Roster.all.first.with(signature: old_card.name, deck:)
  end
  let(:character) do
    Characters::Roster.all.last.with(id: "escondido", position: Characters::Roster.all.size + 1, name: "Duelista Escondido", signature: card.name, upcoming: true)
  end

  before do
    load_catalog
    [ card, old_card ].each { |item| pack.pack_cards.create!(card: item, rarity: "ultra_rare") }
    Banlist.first.entries.create!(card:, status: "forbidden")
    ConverterGroup.find_by!(amount: 10).cards << card
    roster = [ old_character ] + Characters::Roster.all.drop(1) + [ character ]
    Characters::Roster.stubs(:all).returns(roster)
    [ player, admin ].each { |user| user.character_wins.create!(character: old_character.id, wins: 1) }
  end

  def open_to(access) = GameSettings.update!("new_eras", { "access" => access }, admin:, reason: "Teste", version: GameSetting.find_by(key: "new_eras")&.version || 0)

  def log_in(user) = post(api_session_path, params: { email: user.email, password: "duelista123" }, as: :json)

  def pages_with_secrets
    PAGES.select do |_page, path|
      get instance_exec(&path)
      response.body.match?(SECRET)
    end.keys
  end

  def error = [ response.status, response.parsed_body.dig("error", "message") ]

  it "toda rota de leitura do jogador está nesta conferência: rota nova só passa depois de entrar na lista" do
    routes = Rails.application.routes.routes.select { |route| route.verb == "GET" && route.defaults[:controller].to_s.start_with?("api/") }
    names = routes.map { |route| "#{route.defaults[:controller].delete_prefix('api/')}##{route.defaults[:action]}" }

    assert_equal (PAGES.keys + OWN_DUELS).sort, names.reject { |name| name.start_with?("admin/") }.uniq.sort
  end

  it "fechado, nem jogador nem admin acham nada das novas eras em nenhuma página, e as contagens não mudam" do
    [ player, admin ].each do |user|
      log_in(user)
      assert_equal [], pages_with_secrets
    end
    [ api_card_path(card), api_recipe_path(character.id) ].each do |path|
      get path
      assert_response :not_found
    end
    get api_cards_path
    assert_equal Card.where(upcoming: false).count, response.parsed_body.dig("meta", "total")
  end

  it "só para admins, o admin vê tudo numa resposta que nenhum cache compartilha, e o jogador continua sem ver" do
    open_to("admins")
    log_in(player)
    assert_equal [], pages_with_secrets
    get api_cards_path
    assert_match(/public/, response.headers["Cache-Control"])

    log_in(admin)
    assert_equal SHOWN_WHEN_OPEN, pages_with_secrets
    get api_cards_path
    assert_match(/private/, response.headers["Cache-Control"])
  end

  it "a carta nova sai com a era, a escala, o texto do Pêndulo e a página de origem; a do jogo, com a era só quando a chave deixa" do
    open_to("everyone")
    get api_card_path(card)
    assert_equal [ "arcv", 4, "Escala escondida", "https://yugipedia.com/index.php?curid=990004" ],
                 response.parsed_body["data"].values_at("era", "scale", "pendulum_text", "source")
    get api_card_path(old_card)
    assert_equal [ "gx", "https://yugipedia.com/index.php?oldid=2" ], response.parsed_body["data"].values_at("era", "source")
  end

  it "o pacote que abre com uma parte de todas as cartas conta só as do jogo, mesmo com as novas à vista" do
    before = Collections::Progress.new(player).total
    open_to("everyone")

    assert_equal before, Collections::Progress.new(player).first_pool
    assert_equal before[:cards] + 1, Collections::Progress.new(player).total[:cards]
    rule = { "regra" => "porcentagem_do_total", "porcentagem" => 100 }
    CollectionCard.add!(player, Card.where(upcoming: false).ids.index_with(1))
    assert Shop::Availability.for(player).call(rule)[:available]
  end

  it "aberto, o deck diz a época da carta mais nova dele, a coleção conta cada época e o Xyz vai no Extra; fechado, nada disso sai" do
    card.update!(monster_types: %w[Xyz Effect])
    CollectionCard.add!(player, { card.id => 1, old_card.id => 1 })
    log_in(player)
    open_to("everyone")
    put api_deck_path(deck), params: { cards: [ { card_id: old_card.id, section: "main", quantity: 1 }, { card_id: card.id, section: "extra", quantity: 1 } ] }, as: :json
    assert_response :success
    assert_not_includes response.parsed_body.dig("data", "errors").join, "Extra"
    get api_decks_path
    assert_equal [ "arcv" ], response.parsed_body["data"].pluck("era")
    get api_collection_path
    assert_equal [ [ "gx", 1 ], [ "arcv", 1 ] ], response.parsed_body.dig("meta", "eras").map { |era| era.values_at("id", "owned") }

    open_to("off")
    get api_decks_path
    assert_not response.parsed_body["data"].first.key?("era")
    get api_collection_path
    assert_not response.parsed_body["meta"].key?("eras")
  end

  it "a sessão só avisa o site das novas eras para quem pode ver" do
    seen = lambda do |access|
      open_to(access)
      get api_session_path
      response.parsed_body["new_eras"]
    end
    assert_equal [ nil, nil, true ], %w[off admins everyone].map(&seen)
    log_in(admin)
    assert_equal [ nil, true, true ], %w[off admins everyone].map(&seen)
  end

  it "aberto para todos, o jogador vê; fechado de novo, some de tudo menos da cópia dos dados dele, e o que ganhou continua guardado" do
    open_to("everyone")
    log_in(player)
    assert_equal SHOWN_WHEN_OPEN, pages_with_secrets
    get api_cards_path
    assert_match(/public/, response.headers["Cache-Control"])
    CollectionCard.add!(player, { card.id => 3 })
    player.character_wins.create!(character: character.id, wins: 1)
    assert_equal %w[me#export shop#converter], pages_with_secrets - SHOWN_WHEN_OPEN

    open_to("off")
    assert_equal %w[me#export], pages_with_secrets
    assert_equal [ 3, 1 ], [ player.collection_cards.find_by!(card:).quantity, player.character_wins.where(character: character.id).count ]
  end

  it "fechado, chamar a API direto não compra, não monta deck, não importa, não converte, não duela e não troca o avatar" do
    log_in(player)
    Economy::Ledger.post!(player, 300, reason: "duel", key: "partida:1")
    CollectionCard.add!(player, { card.id => 3 })
    unknown = "A carta #{card.id} não está no pool."
    rows = [ { card_id: card.id, section: "main", quantity: 3 } ]

    post purchases_api_shop_path, params: { pack_id: pack.id, count: 1, key: "compra-0001" }, as: :json
    assert_response :not_found
    post api_decks_path, params: { name: "Novo", cards: rows }, as: :json
    assert_equal [ unknown ], response.parsed_body.dig("error", "fields", "cards")
    post validate_api_decks_path, params: { cards: rows }, as: :json
    assert_includes response.parsed_body.dig("data", "errors"), unknown
    [ [ "ydk", "#main\n#{CODE}\n" ], [ "text", "3 Escondida Dragon\n" ] ].each do |kind, content|
      post import_api_decks_path, params: { kind:, content: }, as: :json
      assert_equal [ 422, "Nenhuma carta do arquivo está no pool." ], error, kind
    end
    ConverterGroup.find_by!(amount: 10).group_cards.where.not(card:).delete_all
    assert_equal [], ConverterGroup.find_by!(amount: 10).cards.shown_to(player).to_a
    post duels_api_character_path(character.id), params: { deck_id: deck.id }, as: :json
    assert_response :not_found
    patch avatar_api_me_path, params: { avatar: "character:#{character.id}" }, as: :json
    assert_equal [ 422, "Escolha um avatar da lista." ], error
    assert_equal 300, Economy::Ledger.balance(player)
  end

  it "no duelo, a carta nova sai do catálogo de quem joga; com a chave fechada no meio, a mesa a manda em português e com a imagem nova" do
    odd_eyes = 16_178_681
    card.update!(engine_code: odd_eyes, image_code: GameData::Pictures::NEW + odd_eyes, name_pt: "Dragão Pêndulo", text_pt: "Texto em português")
    match = Match.create!(mode: "1x1", banlist: false, destiny_draw: false, seed: [ 1, 2, 3, 4 ], started_at: Time.current)
    match.players.create!(user: admin, team: 0, seat: 0, deck: { main: [ odd_eyes ] * 40, extra: [], destiny: [] })
    match.players.create!(character: "yugi", team: 1, seat: 1, deck: { main: [ odd_eyes ] * 40, extra: [], destiny: [] })
    match.start!
    log_in(admin)
    sent = lambda do |access|
      open_to(access)
      get api_match_path(match)
      response.parsed_body.dig("data", "view", "cards", odd_eyes.to_s)
    end

    assert_equal [ nil, nil ], %w[admins everyone].map(&sent)
    assert_equal [ "Dragão Pêndulo", "Texto em português", 1_016_178_681 ], sent.call("off").values_at("name_pt", "text_pt", "image")
  end

  describe "a era DM" do
    CHANGED = %w[cards#index cards#details packs#index banlists#index collections#show shop#show].freeze

    def dm_open_to(access) = GameSettings.update!("dm_era", { "access" => access }, admin:, reason: "Teste", version: GameSetting.find_by(key: "dm_era")&.version || 0)

    def pages
      PAGES.transform_values do |path|
        get instance_exec(&path)
        [ response.status, response.headers["Cache-Control"], response.body.sub(/"csrf_token":"[^"]*"/, "") ]
      end
    end

    def store_as(era)
      Card.where(era: %w[dm gx]).update_all(era:)
      Pack.where(era: %w[dm gx]).update_all(era:)
      Catalog::Snapshot.reset!
    end

    def answers(user)
      log_in(user)
      %w[gx dm].map do |era|
        store_as(era)
        pages
      end
    end

    before do
      freeze_time
      player.collection_cards.create!(card: old_card, quantity: 2, obtained_at: Time.current)
      deck.deck_cards.create!(card: old_card, section: "main", quantity: 1)
    end

    it "fechada, toda página responde igual, guardada a carta como DM ou como GX, seja qual for a chave das novas eras" do
      %w[off admins everyone].each do |access|
        open_to(access)
        [ player, admin ].each do |user|
          as_gx, as_dm = answers(user)
          assert_equal as_gx, as_dm, "novas eras: #{access}, #{user.nickname}"
        end
      end
    end

    it "só para admins, o jogador recebe tudo igual, e o admin vê o DM separado numa resposta que nenhum cache compartilha" do
      open_to("everyone")
      dm_open_to("admins")
      as_gx, as_dm = answers(player)
      assert_equal as_gx, as_dm
      assert_match(/public/, as_dm["cards#index"].second)

      as_gx, as_dm = answers(admin)
      different = as_dm.reject { |page, answer| answer == as_gx[page] }
      assert_equal CHANGED, different.keys
      %w[cards#index packs#index collections#show shop#show].each { |page| assert_match(/"(era|id)":"dm"/, different[page].last) }
      assert_match(/private/, as_dm["cards#index"].second)
      assert_includes as_dm["sessions#show"].last, '"dm_era":true'
      assert_not_includes as_dm["sessions#show"].last, "dm_rooms"
    end

    it "aberta para todos, o deck, a coleção e as cartas de cada época separam o DM; o conversor segue com DM e GX juntos" do
      open_to("everyone")
      dm_open_to("everyone")
      as_gx, as_dm = answers(player)
      different = as_dm.reject { |page, answer| answer == as_gx[page] }.keys
      assert_equal CHANGED + %w[decks#index], different

      get api_decks_path
      assert_equal [ "dm" ], response.parsed_body["data"].pluck("era")
      get api_collection_path
      assert_equal [ [ "dm", 1 ], [ "arcv", 0 ] ], response.parsed_body.dig("meta", "eras").map { |era| era.values_at("id", "owned") }
      get details_api_cards_path(era: "gx")
      assert_empty response.parsed_body["data"]
      get details_api_cards_path(era: "dm")
      assert_includes response.parsed_body["data"].keys, old_card.id.to_s
      get api_session_path
      assert_equal [ true, true ], response.parsed_body.values_at("dm_era", "dm_rooms")
    end
  end

  it "nas salas, carta das novas eras só vale quando está aberto para todos, porque o outro jogador também a veria" do
    log_in(admin)
    CollectionCard.add!(admin, { card.id => 3 })
    mine = admin.decks.create!(name: "Teste")
    mine.deck_cards.create!(card:, section: "main", quantity: 3)
    unknown = "A carta #{card.id} não está no pool."

    open_to("admins")
    assert_not_includes Decks::Validator.for(mine).errors, unknown
    assert_includes Decks::Validator.for(mine, everyone: true).errors, unknown
    open_to("everyone")
    assert_not_includes Decks::Validator.for(mine, everyone: true).errors, unknown
  end
end
