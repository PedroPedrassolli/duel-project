require "test_helper"

class Characters::UnlocksTest < ActiveSupport::TestCase
  PREVIOUS = %w[chumley syrus blair alexis chazz bastion zane crowler jesse aster jaden joey kaiba yugi].freeze

  def player(nickname, beaten)
    user = User.create!(email: "#{nickname.downcase}@example.com", password: "duelista123", nickname:, age_group: "18+")
    beaten.each { |character| user.character_wins.create!(character:, wins: 1) }
    user
  end

  def unlocked?(user, id) = Characters::Progress.new(user).unlocked?(Characters::Roster.seen_by(user, id))

  it "guarda o que a ordem nova trancaria e não abre os personagens novos" do
    syrus = player("Syrus", %w[chumley syrus])
    bastion = player("Bastion", %w[chumley syrus blair alexis chazz bastion])
    jaden = player("Jaden", %w[aster jaden])
    novato = player("Novato", [])

    assert_equal 3, Characters::Unlocks.keep(PREVIOUS)

    assert_equal({ syrus.id => %w[blair], bastion.id => %w[zane], jaden.id => %w[joey] },
                 CharacterUnlock.order(:user_id).group_by(&:user_id).transform_values { |rows| rows.map(&:character) })
    assert unlocked?(syrus, "blair")
    assert unlocked?(syrus, "hassleberry")
    assert_not unlocked?(syrus, "alexis")
    assert unlocked?(bastion, "zane")
    assert unlocked?(bastion, "atticus")
    assert_not unlocked?(bastion, "titan")
    assert unlocked?(jaden, "dark_magician_girl")
    assert unlocked?(jaden, "joey")
    assert_not unlocked?(jaden, "kaiba")
    assert_not unlocked?(novato, "syrus")
  end

  it "quem já venceu um personagem pode enfrentá-lo de novo, mesmo com outro antes dele na ordem" do
    veterano = player("Veterano", %w[chumley syrus blair])

    assert_equal 0, Characters::Unlocks.keep(%w[chumley syrus blair])
    assert unlocked?(veterano, "blair")
    assert_not unlocked?(veterano, "atticus")
  end

  it "abrir a era DM guarda a lenda de quem já tinha vencido o Jaden, e fechar não tira nada de ninguém" do
    admin = User.create!(email: "crowler@example.com", password: "duelista123", nickname: "Crowler", age_group: "18+", role: "admin")
    jaden, novato = player("Jaden", %w[aster jaden]), player("Novato", %w[aster])
    veterano = player("Veterano", %w[jaden dark_magician_girl])
    legends = %w[dark_magician_girl joey]
    seen = lambda do |access|
      version = GameSetting.find_by(key: "dm_era")&.version || 0
      GameSettings.update!("dm_era", { "access" => access }, admin:, reason: "Teste", version:)
      [ jaden, novato, veterano ].map { |user| legends.select { |id| unlocked?(user, id) } }
    end
    GameSettings.update!("new_eras", { "access" => "everyone" }, admin:, reason: "Teste", version: 0)

    today = [ %w[dark_magician_girl], [], legends ]
    assert_equal [ today, today, today ], %w[admins everyone off].map(&seen)
    assert_equal [ [ jaden.id, "dark_magician_girl" ] ], CharacterUnlock.pluck(:user_id, :character)
  end

  it "pode rodar de novo sem repetir" do
    player("Syrus", %w[chumley syrus])
    Characters::Unlocks.keep(PREVIOUS)
    Characters::Unlocks.keep(PREVIOUS)

    assert_equal 1, CharacterUnlock.count
  end
end
