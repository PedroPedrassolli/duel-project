require "test_helper"
require Rails.root.join("db/migrate/20261228010000_add_last_seen_at_to_users")

class AddLastSeenAtToUsersTest < ActiveSupport::TestCase
  def player(name) = User.create!(email: "#{name}@example.com", password: "duelista123", nickname: name, age_group: "18+", created_at: day(1))

  def day(number) = Time.zone.local(2026, 12, number, 12)

  def earn(user, reason, time) = travel_to(time) { Economy::Ledger.post!(user, 10, reason:, key: "#{user.id}:#{reason}") }

  def filled(user)
    ActiveRecord::Migration.suppress_messages { AddLastSeenAtToUsers.new.fill_from_history }
    user.reload.last_seen_at
  end

  it "a conta antiga fica com a data mais nova entre o cadastro, a senha digitada e o DP que ela mesma movimentou" do
    jaden = player("jaden")
    assert_equal day(1), filled(jaden)
    jaden.sessions.create!(created_at: day(3))
    assert_equal day(3), filled(jaden)
    jaden.sessions.create!(created_at: day(2), confirmed_at: day(4))
    assert_equal day(4), filled(jaden)
    earn(jaden, "duel", day(5))
    assert_equal day(5), filled(jaden)
  end

  it "o ajuste de DP do admin e o acesso de outro jogador não contam" do
    jaden = player("jaden")
    earn(jaden, "admin", day(6))
    player("syrus").sessions.create!(created_at: day(7))

    assert_equal day(1), filled(jaden)
  end
end
