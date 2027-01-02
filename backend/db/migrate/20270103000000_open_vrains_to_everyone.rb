class OpenVrainsToEveryone < ActiveRecord::Migration[8.1]
  def up = show_to("everyone")

  def down = show_to("off")

  private

  def show_to(access)
    execute <<~SQL
      INSERT INTO game_settings (key, value, version, created_at, updated_at)
      VALUES ('vrains', '{"access": "#{access}"}', 1, now(), now())
      ON CONFLICT (key) DO UPDATE
      SET value = EXCLUDED.value, version = game_settings.version + 1, updated_at = now()
    SQL
  end
end
