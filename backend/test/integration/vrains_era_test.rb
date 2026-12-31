require "test_helper"

class VrainsEraTest < ActionDispatch::IntegrationTest
  include CatalogFixture

  SECRET = /Escondid|99000[1-4]|vrains/i
  CODE = 990_001
  OWN_DUELS = %w[matches#show matches#replay rooms#show].freeze
  PAGES = {
    "cards#index" => -> { api_cards_path }, "cards#details" => -> { details_api_cards_path },
    "cards#show" => -> { api_card_path(card) }, "packs#index" => -> { api_packs_path }, "banlists#index" => -> { api_banlists_path },
    "sessions#show" => -> { api_session_path }, "me#export" => -> { export_api_me_path }, "me#profile" => -> { profile_api_me_path },
    "me#dp" => -> { dp_api_me_path }, "collections#show" => -> { api_collection_path }, "challenges#index" => -> { api_challenges_path },
    "shop#show" => -> { api_shop_path }, "shop#converter" => -> { converter_api_shop_path },
    "shop#converter_group" => -> { converter_group_api_shop_path(10, era: "vrains") }, "missions#index" => -> { api_missions_path },
    "daily_missions#index" => -> { api_daily_missions_path }, "characters#index" => -> { api_characters_path },
    "characters/recipes#index" => -> { recipes_api_characters_path }, "characters/recipes#show" => -> { api_recipe_path(old_character.id) },
    "matches#index" => -> { api_matches_path },
    "rooms#index" => -> { api_rooms_path }, "decks#index" => -> { api_decks_path }, "decks#show" => -> { api_deck_path(deck) },
    "decks#export" => -> { export_api_deck_path(deck, format: "ydk") }
  }.freeze
  MISSION = { "id" => "escondida", "nome" => "Missão Escondida", "descricao" => "Vencer", "objetivo" => { "vitorias_na_regra" => 1 },
              "regra" => { "da_epoca" => "vrains" } }.freeze
  CHALLENGE = { number: 990_001, label: "Desafio Escondido", scope: :win, check: ->(_duel) { true }, era: "vrains" }.freeze
  SHOWN_WHEN_OPEN = %w[cards#index cards#details cards#show packs#index banlists#index sessions#show me#profile collections#show challenges#index
                       shop#show shop#converter_group missions#index characters#index characters/recipes#show].freeze

  let(:player) { User.create!(email: "jaden@example.com", password: "duelista123", nickname: "Jaden", age_group: "18+") }
  let(:admin) { User.create!(email: "crowler@example.com", password: "duelista123", nickname: "Crowler", age_group: "18+", role: "admin") }
  let(:deck) { player.decks.create!(name: "Heróis") }
  let(:card) do
    Card.create!(id: 990_002, engine_code: CODE, name: "Escondida Dragon", name_pt: "Carta Escondida", text: "Escondida", card_type: "Monster",
                 image_code: CODE, source_page: 990_004, era: "vrains")
  end
  let(:pack) do
    Pack.create!(id: 990_003, name: "Pacote Escondido", position: 99, price: 1, cards_per_pack: 5, availability: { "regra" => "sempre" }, source_revision: 1, era: "vrains")
  end
  let(:old_card) { Card.find_by!(name: "Trap Hole") }
  let(:old_character) do
    first = Characters::Roster.all.first
    first.with(signature: old_card.name, deck: first.deck.with(main: { old_card.name => 3 }, extra: {}))
  end
  let(:character) do
    last = Characters::Roster.all.last
    last.with(id: "escondido", position: 1, previous: nil, following: nil, name: "Duelista Escondido", signature: card.name, group: last.group.with(era: "vrains"))
  end
  let(:starter) { Decks::EraStarter.new("era" => "vrains", "nome" => "Deck Escondido", "capa" => [ card.name ], "destiny" => [], "principal" => [], "extra" => []) }

  before do
    load_catalog
    [ card, old_card ].each { |item| pack.pack_cards.create!(card: item, rarity: "ultra_rare") }
    Banlist.find_each { |banlist| banlist.entries.create!(card:, status: "forbidden") }
    ConverterGroup.find_by!(amount: 10).cards << card
    roster = [ old_character, *Characters::Roster.all.drop(1), character ]
    starters = [ *Decks::EraStarter.all, starter ]
    missions = [ *Economy::Missions.all, MISSION ]
    Characters::Roster.stubs(:all).returns(roster)
    Decks::EraStarter.stubs(:all).returns(starters)
    Economy::Missions.stubs(:all).returns(missions)
    [ player, admin ].each { |user| user.character_wins.create!(character: old_character.id, wins: 1) }
  end

  def run = stub_const(Economy::EraChallenges, :LIST, [ *Economy::EraChallenges::LIST, CHALLENGE ]) { super }

  def open_to(access) = GameSettings.update!("vrains", { "access" => access }, admin:, reason: "Teste", version: GameSetting.find_by(key: "vrains")&.version || 0)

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

  it "fechada, nem jogador nem admin acham nada da época em nenhuma página, e as contagens não mudam" do
    [ player, admin ].each do |user|
      log_in(user)
      assert_equal [], pages_with_secrets
    end
    [ api_card_path(card), api_recipe_path(character.id) ].each do |path|
      get path
      assert_response :not_found
    end
    get api_cards_path
    assert_equal Card.where.not(era: "vrains").count, response.parsed_body.dig("meta", "total")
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

  it "aberta para todos, o jogador vê; fechada de novo, some de tudo menos da cópia dos dados dele, e o que ganhou continua guardado" do
    open_to("everyone")
    log_in(player)
    assert_equal SHOWN_WHEN_OPEN, pages_with_secrets
    get api_cards_path
    assert_match(/public/, response.headers["Cache-Control"])
    CollectionCard.add!(player, { card.id => 3 })
    player.character_wins.create!(character: character.id, wins: 1)
    player.user_challenges.create!(number: CHALLENGE[:number])
    assert_equal %w[me#export shop#converter characters/recipes#index], pages_with_secrets - SHOWN_WHEN_OPEN

    open_to("off")
    assert_equal %w[me#export], pages_with_secrets
    assert_equal [ 3, 1 ], [ player.collection_cards.find_by!(card:).quantity, player.character_wins.where(character: character.id).count ]
  end

  it "a banlist segue a chave na lista, na carta, no deck, no deck automático e na sala" do
    CollectionCard.add!(admin, { old_card.id => 3 })
    traits = Decks::Traits.of([ old_card ]).sole
    seen = lambda do |access, user|
      open_to(access)
      log_in(user)
      get api_banlists_path
      listed = response.parsed_body["data"].sole["entries"].find { |entry| entry["card_id"] == old_card.id }["status"]
      get api_cards_path
      shown = response.parsed_body["data"].find { |row| row["id"] == old_card.id }["banlist"]
      copies = [ user, nil ].map do |viewer|
        Decks::Validator.build(admin, [ Decks::Entry.new(old_card.id, "main", 2, false) ], viewer:).errors.none? { |error| error.include?("limitada") } ? 2 : 1
      end
      [ listed, shown, *copies, (Decks::Stock.new(user).copies(traits) if user == admin) ].compact
    end
    today = [ "limited", "limited", 1, 1 ]
    era = [ "semi_limited", "semi_limited", 2, 2 ]

    assert_equal [ today, today, era ], %w[off admins everyone].map { |access| seen.call(access, player) }
    assert_equal [ [ *today, 1 ], [ "semi_limited", "semi_limited", 2, 1, 2 ], [ *era, 2 ] ], %w[off admins everyone].map { |access| seen.call(access, admin) }
  end

  it "a sessão diz ao site as épocas que a pessoa vê" do
    seen = lambda do |access|
      open_to(access)
      get api_session_path
      response.parsed_body["eras"].include?("vrains")
    end
    assert_equal [ false, false, true ], %w[off admins everyone].map(&seen)
    log_in(admin)
    assert_equal [ false, true, true ], %w[off admins everyone].map(&seen)
  end

  it "fechada, chamar a API direto não compra, não monta deck, não importa, não converte, não duela, não recebe deck inicial e não troca o avatar" do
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
    post build_api_decks_path, params: { cards: rows }, as: :json
    assert_equal [ 422, "Escolha cartas que você tem." ], error
    [ [ "ydk", "#main\n#{CODE}\n" ], [ "text", "3 Escondida Dragon\n" ] ].each do |kind, content|
      post import_api_decks_path, params: { kind:, content: }, as: :json
      assert_equal [ 422, "Nenhuma carta do arquivo está no pool." ], error, kind
    end
    post duels_api_character_path(character.id), params: { deck_id: deck.id }, as: :json
    assert_response :not_found
    post api_starter_decks_path, params: { era: "vrains" }, as: :json
    assert_response :not_found
    patch avatar_api_me_path, params: { avatar: "character:#{character.id}" }, as: :json
    assert_equal [ 422, "Escolha um avatar da lista." ], error
    assert_equal 300, Economy::Ledger.balance(player)
  end

  it "no duelo de um admin a carta sai da lista dele; com a chave fechada no meio, a mesa a manda em português e com imagem" do
    decode_talker = 1_861_629
    card.update!(engine_code: decode_talker, image_code: decode_talker, name_pt: "Decodificar Transmissor", text_pt: "Texto em português")
    match = Match.create!(mode: "1x1", banlist: false, destiny_draw: false, seed: [ 1, 2, 3, 4 ], started_at: Time.current)
    match.players.create!(user: admin, team: 0, seat: 0, deck: { main: [ 46_986_414 ] * 40, extra: [ decode_talker ], destiny: [] })
    match.players.create!(character: "yugi", team: 1, seat: 1, deck: { main: [ 46_986_414 ] * 40, extra: [], destiny: [] })
    match.start!
    log_in(admin)
    sent = lambda do |access|
      open_to(access)
      get api_match_path(match)
      response.parsed_body.dig("data", "view", "cards", decode_talker.to_s)
    end

    assert_equal [ nil, nil ], %w[admins everyone].map(&sent)
    assert_equal [ "Decodificar Transmissor", "Texto em português", decode_talker ], sent.call("off").values_at("name_pt", "text_pt", "image")
  end

  it "na sala, a carta e o limite da época só valem quando está aberta para todos, porque o outro jogador também a veria" do
    CollectionCard.add!(admin, { card.id => 3 })
    mine = admin.decks.create!(name: "Teste")
    mine.deck_cards.create!(card:, section: "main", quantity: 3)
    unknown = "A carta #{card.id} não está no pool."
    room = Room.new(owner: admin, code: Room.new_code, max_era: "vrains")

    open_to("admins")
    assert_not_includes Decks::Validator.for(mine).errors, unknown
    assert_includes room.deck_errors(mine), unknown
    assert_not room.valid?
    open_to("everyone")
    assert_not_includes room.deck_errors(mine), unknown
    assert room.valid?
  end

  it "o desafio de ter cartas de cada época conta só as que a pessoa vê" do
    eras = (Card::ERAS - [ "vrains" ]).index_with { 10 }
    win = ->(user) { Economy::EraWin.new(eras:, rival: nil, turns: 10, user:).fits?("cartas_de_cada_era" => 10) }

    open_to("admins")
    assert_equal [ true, false ], [ player, admin ].map(&win)
  end

  it "a carta da semana pula a da época enquanto ela está fechada" do
    weekly = { "id" => "semana", "nome" => "Semana", "objetivo" => { "vitorias_na_semana" => 1 }, "repete" => "semanal", "premio" => { "carta_da_vez" => [ card.name, old_card.name ] } }
    Economy::Missions.stubs(:all).returns([ weekly ])
    prize = -> { Economy::Missions.new(player).send(:prize, weekly).name }

    assert_equal old_card.name, prize.call
    open_to("everyone")
    assert_equal card.name, prize.call
  end
end
