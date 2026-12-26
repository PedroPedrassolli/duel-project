require "test_helper"

describe GameData::DmCards do
  def data(name, konami_id, password) = { "name" => { "en" => name }, "konami_id" => konami_id, "password" => password }

  let(:source) do
    [ data("Machina Force", 6_308, 1), data("Elemental HERO Avian", 6_310, 2), data("Dark Magician", 4_041, 3), data("The Seal of Orichalcos", 9_800, 4), data("Obelisk", nil, 5), data("Kuriboh", 4_064, 6) ]
  end
  let(:pool) do
    [ { "nome" => "Machina Force", "passcode" => 1 }, { "nome" => "Elemental HERO Avian", "passcode" => 2 }, { "nome" => "KURIBOH", "numero_interno" => 9 },
      { "nome" => "The Seal of Orichalcos", "passcode_oficial" => 4 }, { "nome" => "Obelisk", "passcode" => 5 }, { "nome" => "Mystic \"Anime\" Card" }, { "nome" => "Dark Magician", "passcode" => 3 } ]
  end
  let(:cards) { GameData::DmCards.new(source:, pool:) }

  it "é do DM a carta numerada até o fim de 2004, achada pelo passcode, pelo da impressão ou pelo nome; sem número, é do GX" do
    _(cards.names).must_equal [ "Dark Magician", "KURIBOH", "Machina Force" ]
    _(cards.summary).must_equal({ dm: 3, gx: 4, sem_numero: 2 })
  end

  it "o arquivo gerado volta igual ao ser lido" do
    _(YAML.safe_load(cards.file)).must_equal cards.names
  end
end
