require "test_helper"

class Characters::RosterDmEraTest < ActiveSupport::TestCase
  let(:today) { Characters::Roster.all(dm: false) }
  let(:with_dm) { Characters::Roster.load([ file_fixture("personagens_dm.yml"), *Characters::Roster::FILES ]) }

  before do
    today
    Characters::Roster.stubs(:all).returns(with_dm)
    Characters::Roster.stubs(:all).with(dm: true).returns(with_dm)
    Characters::Roster.stubs(:all).with(dm: false).returns(today)
  end

  def open_to(new_eras, dm_era)
    { "new_eras" => new_eras, "dm_era" => dm_era }.each { |key, access| GameSetting.find_or_initialize_by(key:).update!(value: { access: }) }
    Current.reset
  end

  def seen(user) = [ Characters::Roster.shown_to(user).map(&:era).uniq, Characters::Roster.find_for(user, "tea")&.position ]

  it "os rivais do DM são a primeira trilha, com o prêmio pela posição, e só aparecem para quem vê a era" do
    open_to("everyone", "off")
    assert_equal [ %w[gx 5ds zexal arcv], nil ], seen(nil)

    open_to("everyone", "admins")
    assert_equal [ %w[gx 5ds zexal arcv], nil ], seen(User.new)
    assert_equal [ %w[dm gx 5ds zexal arcv], 1 ], seen(User.new(role: "admin"))
    assert_equal [ [ "tea", 1, 40 ], [ "mokuba", 2, 82 ] ], with_dm.first(2).map { |character| [ character.id, character.position, character.victory_bonus ] }
    assert_equal today, with_dm.drop(2)
  end

  it "se a chave fecha no meio do duelo, o rival do DM continua valendo para o prêmio dele" do
    open_to("everyone", "off")
    assert_equal [ "Téa", 40 ], Characters::Roster.seen_by(nil, "tea").then { |character| [ character.name, character.victory_bonus ] }
    assert_nil Characters::Roster.seen_by(nil, nil)
  end

  it "com as novas eras fechadas, o jogador vê só a trilha do jogo" do
    open_to("off", "everyone")
    assert_equal [ %w[gx], nil ], seen(nil)
  end
end
