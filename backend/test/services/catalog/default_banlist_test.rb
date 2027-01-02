require "test_helper"

describe Catalog::DefaultBanlist do
  let(:seeds) { Rails.root.join("db/seeds/jogo") }
  let(:file) { YAML.safe_load_file(seeds.join("banlist.yml")) }
  let(:statuses) { Catalog::DefaultBanlist.new(seeds).statuses }
  let(:lists) { %w[banlist.yml banlist_vrains.yml].index_with { |name| YAML.safe_load_file(seeds.join(name)) } }

  def pool
    @pool ||= begin
      exceptions = GameData::Pool.exceptions(seeds)
      old = YAML.safe_load_file(seeds.join("cartas.yml")).select { |card| GameData::Pool.engine_code(card, exceptions) }
      (old + GameData::Pool.new_cards(seeds)).group_by { |card| card["nome"] }
    end
  end

  def copies(list) = (list["cartas"] + list["texto_antigo"]).to_h { |card| [ card["nome"], Catalog::DefaultBanlist::COPIES.fetch(card["status"]) ] }
  def characters(file_name) = Characters::Roster.all.select { |character| file_name == "banlist_vrains.yml" || character.group.era != "vrains" }
  def old_text = YAML.safe_load_file(seeds.join("cobertura.yml"))["excecoes"].select { |card| card["motivo"] == "pre_errata" }.pluck("nome")

  it "são as listas oficiais de janeiro de 2017 e de 2020 inteiras, e cada nome é de uma carta só do pool" do
    _(lists.transform_values { |list| list["cartas"].pluck("status").tally }).must_equal({
      "banlist.yml" => { "proibida" => 56, "limitada" => 76, "semi_limitada" => 13 },
      "banlist_vrains.yml" => { "proibida" => 77, "limitada" => 62, "semi_limitada" => 32 }
    })
    lists.each_value do |list|
      names = list["cartas"].pluck("nome")

      _(names).must_equal names.uniq
      _(names.reject { |name| pool[name]&.one? }).must_be_empty
    end
  end

  it "a carta que joga com o texto antigo nunca fica mais solta em 2020 do que na lista de 2017" do
    before, after = lists.values.map { |list| copies(list) }

    _(old_text.select { |name| after.fetch(name, 3) > before.fetch(name, 3) }).must_be_empty
    _(lists["banlist_vrains.yml"]["texto_antigo"].pluck("nome") - lists["banlist.yml"]["texto_antigo"].pluck("nome"))
      .must_equal [ "Destiny HERO - Disk Commander", "Witch of the Black Forest" ]
  end

  it "a carta que joga com o texto antigo segue proibida, e sai desta parte quando ganhar o texto novo" do
    official = file["cartas"].to_h { |card| card.values_at("nome", "status") }

    _(file["texto_antigo"].size).must_equal 14
    _(file["texto_antigo"].pluck("nome") - old_text).must_be_empty
    _(file["texto_antigo"].select { |card| card["status"] == official[card["nome"]] }).must_be_empty
    _(statuses.values_at("Chaos Emperor Dragon - Envoy of the End", "Ring of Destruction")).must_equal %w[proibida proibida]
  end

  it "todo deck de personagem pode ser copiado igual, com o Extra Deck, e vale na sala com banlist" do
    names = Characters::Roster.all.flat_map { |character| character.deck.card_names }.uniq
    ids = names.each_with_index.to_h
    cards = names.to_h { |name| [ ids[name], Card.new(id: ids[name], name:, monster_types: pool.fetch(name).sole["tipos"].to_a) ] }

    lists.each_key do |file_name|
      banlist = Catalog::DefaultBanlist.new(seeds, file_name).statuses.slice(*names).to_h { |name, status| [ ids[name], Catalog::Importer::STATUSES.fetch(status) ] }
      roster = characters(file_name)
      refused = roster.to_h do |character|
        entries = { "main" => character.deck.main, "extra" => character.deck.extra }.flat_map do |section, list|
          list.map { |name, quantity| Decks::Entry.new(ids[name], section, quantity, false) }
        end
        collection = entries.to_h { |entry| [ entry.card_id, entry.quantity ] }
        [ character.id, Decks::Validator.new(entries:, cards:, banlist:, collection:).errors ]
      end

      _(refused.size).must_equal roster.size
      _(refused.reject { |_character, errors| errors.empty? }).must_be_empty
      _(banlist.size).must_be :>, 30
    end
  end

  it "só fica mais solta que a lista na carta que algum personagem usa, e só até as cópias dele" do
    limits = Catalog::DefaultBanlist::COPIES

    lists.each do |file_name, list|
      most = characters(file_name).flat_map { |character| character.deck.main.to_a + character.deck.extra.to_a }.group_by(&:first).transform_values { |rows| rows.map(&:last).max }
      loosened = Catalog::DefaultBanlist.new(seeds, file_name).statuses

      _(copies(list).reject { |name, copies| limits.fetch(loosened[name], 3) == [ copies, most[name].to_i ].max }).must_be_empty
      _(loosened.keys - copies(list).keys).must_be_empty
    end
  end

  it "os rivais do VRAINS soltam só o Firewall Dragon, na lista de 2020" do
    list = copies(lists["banlist_vrains.yml"])
    used = ->(roster) { roster.flat_map { |character| character.deck.main.to_a + character.deck.extra.to_a }.group_by(&:first).transform_values { |rows| rows.map(&:last).max } }
    newer, older = Characters::Roster.all.partition { |character| character.era == "vrains" }.map(&used)

    _(newer.select { |name, amount| amount > [ list.fetch(name, 3), older[name].to_i ].max }).must_equal({ "Firewall Dragon" => 1 })
  end

  it "os rivais do DM soltam só duas cartas da lista" do
    listed = (file["cartas"] + file["texto_antigo"]).to_h { |card| card.values_at("nome", "status") }

    _(listed["Temple of the Kings"]).must_equal "proibida"
    _(listed["Exchange of the Spirit"]).must_equal "proibida"
    _(statuses.values_at("Temple of the Kings", "Exchange of the Spirit")).must_equal [ nil, "limitada" ]
  end
end
