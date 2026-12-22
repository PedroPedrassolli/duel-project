require "test_helper"

describe "a banlist das novas eras" do
  let(:seeds) { Rails.root.join("db/seeds/jogo") }
  let(:list) { YAML.safe_load_file(seeds.join("banlist_novas_eras.yml"))["cartas"] }

  it "tem só cartas das novas eras, sem repetir, cada uma com a situação dela" do
    names = list.pluck("nome")

    _(names - GameData::Pool.new_cards(seeds).pluck("nome")).must_be_empty
    _(names).must_equal names.uniq
    _(list.pluck("status").tally).must_equal({ "proibida" => 25, "limitada" => 44, "semi_limitada" => 8 })
  end

  it "não mexe nas cartas que já têm lista" do
    _(list.pluck("nome") & YAML.safe_load_file(seeds.join("banlist.yml"))["cartas"].pluck("nome")).must_be_empty
  end
end
