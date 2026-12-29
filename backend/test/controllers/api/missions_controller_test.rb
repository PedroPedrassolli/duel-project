require "test_helper"

class Api::MissionsControllerTest < ActionDispatch::IntegrationTest
  it "lista as missões com o progresso do jogador; sem login, nada" do
    get api_missions_path
    assert_equal 401, response.status

    pack = Pack.create!(name: "Test of Luck", position: 1, price: 100, cards_per_pack: 5, availability: { regra: "missao", missao: "reino_dos_duelistas" })
    pack.pack_cards.create!(card: Card.create!(engine_code: 1, name: "Time Wizard", source_revision: 1), rarity: "common")
    user = User.create!(email: "jaden@example.com", password: "duelista123", nickname: "JadenYuki", age_group: "18+")
    post api_session_path, params: { email: user.email, password: "duelista123" }, as: :json
    get api_missions_path

    first = response.parsed_body["data"].first
    assert_equal 24, response.parsed_body["data"].size
    assert_equal({ "id" => "reino_dos_duelistas", "name" => "Reino dos Duelistas", "goal" => "Vencer 5 duelos do DM", "progress" => 0, "target" => 5,
                   "done" => false, "repeats" => false, "era" => "dm", "reward" => "Abre Teste de Sorte na loja" }, first)
    assert_equal({ "hint" => "Conta a vitória de todo duelo com pelo menos 3 turnos e 1 minuto." }, response.parsed_body["meta"])
  end
end
