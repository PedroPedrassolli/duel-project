require "test_helper"

class Api::DailyMissionsControllerTest < ActionDispatch::IntegrationTest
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
