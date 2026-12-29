require "test_helper"

class Api::ChallengesControllerTest < ActionDispatch::IntegrationTest
  let(:user) { User.create!(email: "jaden@example.com", password: "duelista123", nickname: "JadenYuki", age_group: "18+") }

  it "lista os desafios sem os dois de Match, com os que o jogador concluiu" do
    user.user_challenges.create!(number: 26)
    post api_session_path, params: { email: user.email, password: "duelista123" }, as: :json
    get api_challenges_path

    data = response.parsed_body["data"]
    challenges = data["challenges"].index_by { |challenge| challenge["number"] }
    assert_equal [ 1, 128, 102 ], [ data["done"], data["total"], data["challenges"].size ]
    assert_empty [ 25, 38 ] & challenges.keys
    assert_equal({ "number" => 26, "label" => "Empatar um duelo", "done" => true, "dp" => 1_500 }, challenges[26])
    refute challenges[39]["done"]
  end

  it "quem concluiu com a contagem antiga continua com o desafio, e a lista mostra a contagem nova" do
    user.user_challenges.create!(number: 4)
    post api_session_path, params: { email: user.email, password: "duelista123" }, as: :json
    get api_challenges_path

    challenges = response.parsed_body.dig("data", "challenges").index_by { |challenge| challenge["number"] }
    assert_equal({ "number" => 4, "label" => "Causar 15.000 ou mais de dano num duelo", "done" => true, "dp" => 1_500 }, challenges[4])
    assert_equal [ "Acertar a moeda 5 vezes seguidas", false ], challenges[104].values_at("label", "done")
  end

  it "os desafios das outras épocas vêm numa lista própria, e o total conta as duas" do
    [ 26, 212 ].each { |number| user.user_challenges.create!(number:) }
    post api_session_path, params: { email: user.email, password: "duelista123" }, as: :json
    get api_challenges_path

    data = response.parsed_body["data"]
    assert_equal [ 2, 128 ], data.values_at("done", "total")
    assert_equal [ 1, 26 ], data["eras"].values_at("done", "total")
    assert_equal({ "number" => 212, "label" => "Vencer Leo Akaba", "done" => true, "dp" => 1_500 }, data["eras"]["challenges"].find { |challenge| challenge["number"] == 212 })
  end

  it "sem login, nada" do
    get api_challenges_path

    assert_equal 401, response.status
  end
end
