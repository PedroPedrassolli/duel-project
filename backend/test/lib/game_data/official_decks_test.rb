require "test_helper"

describe GameData::OfficialDecks do
  def card(name, *products, region: "en")
    { "name" => { "en" => name }, "sets" => { region => products.map { |product| { "set_name" => product } } } }
  end

  def cards(prefix, amount, *products, **) = Array.new(amount) { |number| card("#{prefix} #{number.to_s.rjust(2, "0")}", *products, **) }
  def official(source) = GameData::OfficialDecks.new(source:, names: source.map { |data| data.dig("name", "en") } - [ "De fora" ])

  it "junta as cartas de cada deck que a Konami vendeu, só com as do pool" do
    source = cards("Dragão", 20, "Structure Deck: Dragon's Roar") + [ card("De fora", "Structure Deck: Dragon's Roar") ]

    _(official(source).decks).must_equal [ { nome: "Structure Deck: Dragon's Roar", cartas: source.first(20).map { |data| data.dig("name", "en") } } ]
    _(official(source).summary).must_equal({ decks: 1, cartas: 20 })
  end

  it "conta também o deck que só saiu no Japão, e pula coleção, pacote de outro jogo e deck com poucas cartas" do
    source = cards("Zumbi", 20, "Structure Deck: Undead World", region: "ja") + cards("Avulsa", 25, "Legend of Blue Eyes White Dragon") +
             cards("Rápida", 25, "Speed Duel Starter Deck: Destiny Masters") + cards("Pouca", 19, "Starter Deck: Joey")

    _(official(source).decks.pluck(:nome)).must_equal [ "Structure Deck: Undead World" ]
  end

  it "o relançamento com quase as mesmas cartas fica de fora" do
    source = cards("Guerreiro", 21, "Structure Deck: Warrior's Triumph", "Structure Deck: Warrior's Triumph Special Edition") + cards("Extra", 9, "Structure Deck: Warrior's Triumph Special Edition")

    _(official(source).decks.pluck(:nome)).must_equal [ "Structure Deck: Warrior's Triumph Special Edition" ]
  end

  it "o arquivo do jogo tem decks de cada época que veio depois do GX" do
    seeds = Rails.root.join("db/seeds/jogo")
    eras = GameData::Pool.new_cards(seeds).to_h { |card| card.values_at("nome", "era") }
    ready = YAML.safe_load_file(seeds.join("decks_prontos_vrains.yml")).pluck("cartas")
    with_era = (eras.values.uniq - [ "gx" ]).index_with { |era| ready.count { |names| names.count { |name| eras[name] == era } >= 10 } }

    _(with_era.select { |_era, decks| decks < 8 }).must_be_empty
  end

  it "o arquivo gerado volta igual ao ser lido, mesmo com aspas no nome" do
    source = cards("Spirit Message \"I\"", 20, "Starter Deck: Yugi")

    _(YAML.safe_load(official(source).file)).must_equal official(source).decks.map(&:stringify_keys)
  end
end
