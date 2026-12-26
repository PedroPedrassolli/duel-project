require "test_helper"

class Api::CharactersControllerTest < ActionDispatch::IntegrationTest
  include StarterDeckCards
  include CharacterCards

  def player(name) = User.create!(email: "#{name.downcase}@example.com", password: "duelista123", nickname: name, age_group: "18+")

  let(:jaden) { player("Jaden") }

  def log_in(user = jaden) = post api_session_path, params: { email: user.email, password: "duelista123" }, as: :json

  def error = response.parsed_body.dig("error", "message")

  it "pede login" do
    get api_characters_path

    assert_response :unauthorized
  end

  it "lista os personagens na ordem: vencido, liberado e bloqueado com a dica" do
    load_character_cards("chumley")
    jaden.character_wins.create!(character: "chumley", wins: 2)
    log_in
    get api_characters_path

    data = response.parsed_body["data"]
    chumley, syrus, hassleberry = data["characters"].first(3)
    assert_equal 30, data["characters"].size
    assert_equal [ "beaten", 2, 40, "Master of Oz", { "id" => "alunos", "name" => "Alunos da Academia", "short" => "Alunos" }, "Show de Oz" ],
                 [ chumley["status"], chumley["wins"], chumley["bonus"], chumley.dig("signature", "name"), chumley["group"], chumley["deck"] ]
    assert_equal [ "unlocked", nil, nil ], [ syrus["status"], syrus["unlock_hint"], syrus["signature"] ]
    assert_equal [ 2, 3 ], [ chumley["level"], syrus["level"] ]
    assert_equal [ "locked", "Vença Syrus para liberar." ], hassleberry.values_at("status", "unlock_hint")
  end

  it "com as novas eras abertas, são quatro trilhas, e a primeira de cada uma já vem liberada" do
    log_in
    get api_characters_path
    assert(response.parsed_body.dig("data", "characters").none? { |character| character.key?("era") || character.key?("era_bonus") })

    GameSetting.create!(key: "new_eras", value: { access: "everyone" })
    get api_characters_path
    characters = response.parsed_body.dig("data", "characters")
    open = characters.select { |character| character["status"] == "unlocked" }
    assert_equal [ 62, %w[chumley trudge bronk gong], %w[gx 5ds zexal arcv] ], [ characters.size, open.pluck("id"), open.pluck("era") ]
    assert_equal [ 50 ], characters.pluck("era_bonus").uniq
    assert_equal "Vença Trudge para liberar.", characters.find { |character| character["id"] == "luna" }["unlock_hint"]
  end

  it "com a era DM aberta, a trilha dela vem primeiro, e a Téa já está liberada" do
    load_character_cards("tea")
    log_in
    %w[new_eras dm_era].each { |key| GameSetting.create!(key:, value: { access: "everyone" }) }
    get api_characters_path
    characters = response.parsed_body.dig("data", "characters")
    tea, mokuba = characters.first(2)

    assert_equal %w[dm gx 5ds zexal arcv], characters.pluck("era").uniq
    assert_equal [ "Téa", "unlocked", 40, "Dancing Fairy", "Amigos" ], [ *tea.values_at("name", "status", "bonus"), tea.dig("signature", "name"), tea.dig("group", "short") ]
    assert_equal [ "locked", "Vença Téa para liberar." ], mokuba.values_at("status", "unlock_hint")
  end

  it "começa o duelo com um deck do jogador e a mesa mostra o personagem" do
    load_starter_deck_cards
    load_character_cards("chumley")
    Decks::StarterDeck.give_to(jaden)
    log_in
    post duels_api_character_path("chumley"), params: { deck_id: jaden.decks.sole.id }, as: :json

    assert_response :created
    match_id = response.parsed_body.dig("data", "match_id")
    get api_session_path
    assert_equal match_id, response.parsed_body.dig("duel", "match_id")
    get api_match_path(match_id)
    data = response.parsed_body["data"]
    assert_equal [ "chumley", nil ], data.values_at("character", "room_code")
    assert_equal %w[Chumley Jaden], data["players"].pluck("nickname").sort
    assert jaden.decks.sole.last_used_at
  end

  it "com uma sala aberta, pergunta antes (409 com o código); com replace, sai da sala e o duelo começa" do
    load_starter_deck_cards
    load_character_cards("chumley")
    Decks::StarterDeck.give_to(jaden)
    room = Room.create!(owner: jaden, code: "ABC234")
    room.players.create!(user: jaden, seat: 0)
    log_in
    post duels_api_character_path("chumley"), params: { deck_id: jaden.decks.sole.id }, as: :json

    assert_equal [ 409, "Você já está na sala ABC234.", 0 ], [ response.status, error, Match.count ]
    post duels_api_character_path("chumley"), params: { deck_id: jaden.decks.sole.id, replace: true }, as: :json
    assert_equal [ 201, false ], [ response.status, Room.exists?(room.id) ]
  end

  it "recusa o personagem bloqueado, o que não existe e o deck de outro jogador" do
    load_starter_deck_cards
    syrus = player("Syrus")
    Decks::StarterDeck.give_to(syrus)
    Decks::StarterDeck.give_to(jaden)
    log_in

    post duels_api_character_path("syrus"), params: { deck_id: jaden.decks.sole.id }, as: :json
    assert_equal [ 422, "Vença Chumley para liberar Syrus." ], [ response.status, error ]
    post duels_api_character_path("pegasus"), params: { deck_id: jaden.decks.sole.id }, as: :json
    assert_response :not_found
    post duels_api_character_path("chumley"), params: { deck_id: syrus.decks.sole.id }, as: :json
    assert_response :not_found
    post duels_api_character_path("chumley"), params: { deck_id: [ jaden.decks.sole.id ] }, as: :json
    assert_response :bad_request
  end
end
