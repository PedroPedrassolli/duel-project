require "test_helper"

class Api::DailyMissionsControllerTest < ActionDispatch::IntegrationTest
  it "conta os duelos de hoje de uma vez só, sem uma consulta por duelo" do
    user = User.create!(email: "jaden@example.com", password: "duelista123", nickname: "JadenYuki", age_group: "18+")
    Economy::DailyMissions.stubs(:of_day).returns(Economy::DailyMissions.all.select { |mission| %w[jogar_2 personagens_2 magias_5].include?(mission["id"]) })
    2.times do |index|
      match = Match.create!(mode: "1x1", banlist: true, destiny_draw: false, seed: [ 1, 2, 3, 4 ], started_at: 20.minutes.ago, finished_at: 5.minutes.ago,
                            status: "finished", winner_team: 0, turn: 6, finish_reason: "duel", stats: { "teams" => [ { "spells" => 2 + index }, {} ] })
      match.players.create!(user:, team: 0, seat: 0, deck: {})
      match.players.create!(team: 1, seat: 1, deck: {}, character: "chumley")
    end
    post api_session_path, params: { email: user.email, password: "duelista123" }, as: :json
    get api_daily_missions_path

    assert_equal [ [ "Jogar 2 duelos", 2, 2 ], [ "Ativar 5 magias", 5, 5 ], [ "Vencer 2 duelos contra personagens", 2, 2 ] ],
                 response.parsed_body["data"].map { |mission| mission.values_at("name", "progress", "target") }
  end

  it "lista as missões de hoje com o progresso do jogador; sem login, nada" do
    get api_daily_missions_path
    assert_equal 401, response.status

    user = User.create!(email: "jaden@example.com", password: "duelista123", nickname: "JadenYuki", age_group: "18+")
    post api_session_path, params: { email: user.email, password: "duelista123" }, as: :json
    get api_daily_missions_path

    data = response.parsed_body["data"]
    assert_equal Economy::DailyMissions.of_day(Date.current).pluck("id"), data.pluck("id")
    assert_equal %w[id name difficulty difficulty_label dp progress target done], data.first.keys
    assert_equal [ 0, false ], data.first.values_at("progress", "done")
    assert_equal "Contam os duelos do dia com pelo menos 3 turnos e 1 minuto. Missões novas à meia-noite (horário de Brasília).",
                 response.parsed_body.dig("meta", "hint")
  end
end
