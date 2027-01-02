require "test_helper"

describe GameData::NewPacks do
  let(:cards) { [] }
  let(:source) { [] }

  def card(name, era: "5ds", type: "Spell", race: nil, series: nil, sets: nil)
    code = cards.size + 1
    cards << { "nome" => name, "passcode" => code, "era" => era, "tipo" => type, "raca" => race }
    source << { "password" => code, "konami_id" => 1_000 - code, "series" => series, "sets" => sets }
  end

  def packs(*themes) = GameData::NewPacks.new(source:, cards:, themes: themes.map(&:deep_stringify_keys))

  def names(packs) = packs.packs.to_h { |pack| [ pack[:name], pack[:cards].pluck(:name).sort ] }

  it "põe cada carta no primeiro pacote em que cabe: pela família, pelo Tipo de quem não tem família e, no básico, pelo que sobrou" do
    card("Junk Synchron", type: "Monster", race: "Warrior", series: %w[Junk Synchron])
    card("Lonely Warrior", type: "Monster", race: "Warrior")
    card("Blackwing Warrior", type: "Monster", race: "Warrior", series: %w[Blackwing])
    card("Old Hero", era: "zexal", type: "Monster", race: "Warrior", series: %w[HERO])
    card("Spell")

    shop = packs({ nome: "Lendas", era: "5ds", faixa: "tema", eras: %w[5ds zexal], temas: %w[HERO] },
                 { nome: "Sucata", era: "5ds", faixa: "topo", dono: "yusei", temas: %w[Junk], racas: %w[Warrior] },
                 { nome: "Monstros", era: "5ds", faixa: "basico", tipo: "Monster" }, { nome: "Resto", era: "5ds", faixa: "basico" })

    _(names(shop)).must_equal({ "Monstros" => [ "Blackwing Warrior" ], "Resto" => [ "Spell" ], "Lendas" => [ "Old Hero" ],
                                "Sucata" => [ "Junk Synchron", "Lonely Warrior" ] })
    _(shop.summary).must_equal({ "5ds" => "4 pacotes, 5 cartas" })
  end

  it "a carta citada pelo nome entra no pacote mesmo sem família, e o básico de um Tipo só leva a família e o Tipo dele" do
    card("Linkuriboh", era: "vrains", type: "Monster", race: "Cyberse", series: %w[Kuriboh])
    card("Cyberse Wizard", era: "vrains", type: "Monster", race: "Cyberse", series: %w[Cyber])
    card("Lonely Cyberse", era: "vrains", type: "Monster", race: "Cyberse")
    card("Lonely Warrior", era: "vrains", type: "Monster", race: "Warrior")

    shop = packs({ nome: "Códigos", era: "vrains", faixa: "topo", dono: "playmaker", temas: %w[Code], cartas: %w[Linkuriboh] },
                 { nome: "Rede", era: "vrains", faixa: "basico", temas: %w[Cyber], racas: %w[Cyberse] }, { nome: "Resto", era: "vrains", faixa: "basico" })

    _(names(shop)).must_equal({ "Rede" => [ "Cyberse Wizard", "Lonely Cyberse" ], "Resto" => [ "Lonely Warrior" ], "Códigos" => [ "Linkuriboh" ] })
    _(shop.packs.pluck(:price)).must_equal [ 175, 175, 250 ]
  end

  it "abre o básico sempre, o de tema com 50% de um anterior e o do topo vencendo o dono, com o preço da era e da faixa" do
    themes = %w[A B C].map { |name| { nome: name, era: "5ds", faixa: "tema" } }
    shop = packs({ nome: "Topo", era: "arcv", faixa: "topo", dono: "yuya" }, { nome: "Da missão", era: "arcv", faixa: "missao", missao: "varrida" }, *themes, { nome: "Básico", era: "5ds", faixa: "basico", partes: 2 }).packs

    _(shop.map { |pack| [ pack[:name], pack[:price], pack[:rule].values.first(2).last ] }).must_equal [
      [ "Básico 1", 100, "sempre" ], [ "Básico 2", 100, "sempre" ], [ "A", 150, "Básico 1" ], [ "B", 150, "Básico 2" ], [ "C", 150, "A" ], [ "Da missão", 200, "varrida" ],
      [ "Topo", 225, "yuya" ]
    ]
    _(shop.third[:rule]).must_equal({ "regra" => "porcentagem_de_pacote", "pacote" => "Básico 1", "porcentagem" => 50 })
  end

  it "divide as partes pela ordem de lançamento e dá a raridade pela impressa, com as cotas dos pacotes do jogo" do
    ranks = { "Secret Rare" => 2, "Super Rare" => 2, "Rare" => 3, "Common" => 13 }
    ranks.each { |rarity, amount| amount.times { |index| card("#{rarity} #{index}", sets: { "ja" => [ { "rarities" => [ rarity ] } ] }) } }
    card("Reprint", sets: { "en" => [ { "rarities" => [ "Common" ] }, { "rarities" => [ "Ultra Rare", "Common" ] } ] })
    20.times { |index| card("Older #{index}") }

    newest = packs({ nome: "Pacote", era: "5ds", faixa: "basico", partes: 2 }).packs.last
    by_rarity = newest[:cards].group_by { |item| item[:rarity] }.transform_values { |list| list.pluck(:name) }

    _(newest[:cards].size).must_equal 20
    _(by_rarity.transform_values(&:size)).must_equal({ "ultra_rara" => 2, "super_rara" => 3, "rara" => 4, "comum" => 11 })
    _(by_rarity["ultra_rara"]).must_equal [ "Secret Rare 0", "Secret Rare 1" ]
    _(by_rarity["super_rara"]).must_equal [ "Super Rare 0", "Super Rare 1", "Rare 0" ]
  end

  it "escreve um YAML que volta igual, com o aviso de que é gerado e a ordem depois dos pacotes do jogo" do
    card("D.D. \"Quote\"", series: [ "D.D." ])
    file = packs({ nome: "Pacote", era: "5ds", faixa: "basico" }).file

    _(file.lines.first).must_match(/\A# Pacotes com as cartas que entram depois/)
    _(YAML.safe_load(file)).must_equal [
      { "nome" => "Pacote", "ordem" => 101, "era" => "5ds", "preco" => 100, "cartas_por_pacote" => 5, "regra" => { "regra" => "sempre" },
        "cartas" => [ { "nome" => "D.D. \"Quote\"", "passcode" => 1, "raridade" => "comum" } ] }
    ]
  end
end
