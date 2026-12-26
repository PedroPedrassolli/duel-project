require "test_helper"

class DmEraTest < ActiveSupport::TestCase
  let(:admin) { User.new(role: "admin") }
  let(:player) { User.new(role: "player") }

  def set(new_eras, dm_era)
    GameSetting.delete_all
    { "new_eras" => new_eras, "dm_era" => dm_era }.each { |key, access| GameSetting.create!(key:, value: { access: }) }
    Current.reset
  end

  def open_to = [ DmEra.open?, DmEra.open_to?(nil), DmEra.open_to?(player), DmEra.open_to?(admin) ]

  it "nasce fechada para todos, até para o admin" do
    assert_equal [ "off", [ false ] * 4 ], [ DmEra.access, open_to ]
  end

  it "só para admins, só o admin vê; para todos, todos veem" do
    set("everyone", "off")
    assert_equal [ false ] * 4, open_to
    set("everyone", "admins")
    assert_equal [ false, false, false, true ], open_to
    set("everyone", "everyone")
    assert_equal [ true ] * 4, open_to
  end

  it "ninguém vê a era DM sem ver também as novas eras" do
    set("off", "everyone")
    assert_equal [ false ] * 4, open_to
    set("admins", "everyone")
    assert_equal [ false, false, false, true ], open_to
  end

  it "fechada, a carta guardada como DM aparece como GX, e o GX busca as duas; aberta, cada uma é a sua" do
    assert_equal %w[gx gx 5ds zexal arcv], Card::ERAS.map { |era| DmEra.shown(era, false) }
    assert_equal Card::ERAS, Card::ERAS.map { |era| DmEra.shown(era, true) }
    assert_equal [ %w[dm gx], %w[5ds] ], %w[gx 5ds].map { |era| DmEra.stored(era, false) }
    assert_equal [ %w[dm], %w[gx] ], %w[dm gx].map { |era| DmEra.stored(era, true) }
    assert_equal [ %w[gx 5ds zexal arcv], %w[dm gx 5ds zexal arcv] ], [ false, true ].map { |open| DmEra.eras(open) }
  end
end
