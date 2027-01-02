require "test_helper"

class Catalog::PacksByEraTest < ActiveSupport::TestCase
  ERAS = %w[dm gx].freeze

  let(:shelf) { YAML.safe_load_file(Rails.root.join("db/seeds/jogo/pacotes_por_epoca.yml")) }
  let(:newer_covers) { YAML.safe_load_file(Rails.root.join("db/seeds/jogo/capas_dos_pacotes.yml")) }
  let(:eras) { Card.pluck(:id, :era).to_h }
  let(:names) { Card.pluck(:id, :name).to_h }

  it "cada pacote só tem carta da época dele, com capa própria, e toda carta dos pacotes sai de algum da época dela" do
    Catalog::Importer.new.run
    open = Pack.on_sale.order(:position, :id).to_h { |pack| [ pack, pack.pack_cards.pluck(:card_id) ] }

    assert_equal({ "dm" => 41, "gx" => 38, "5ds" => 24, "zexal" => 25, "arcv" => 30 }, open.keys.map(&:era).tally)
    assert_equal [], open.flat_map { |pack, cards| cards.reject { |id| eras.fetch(id) == pack.era }.map { |id| [ pack.name, names.fetch(id) ] } }

    chosen = shelf.select { |row| row["capa"] }.map { |row| row.values_at("nome", "capa") } + newer_covers.to_a
    assert_equal open.keys.map(&:name).sort, chosen.map(&:first).sort
    covers = open.to_h { |pack, cards| [ pack.name, cards.find { |id| names.fetch(id) == chosen.to_h[pack.name] } ] }
    assert_equal [], covers.select { |_name, card_id| card_id.nil? }.keys
    assert_equal covers.values.uniq, covers.values
    assert_equal open.keys.to_h { |pack| [ pack.name, pack.cover_code ] }, covers.transform_values { |id| Card.find(id).engine_code }

    original = %w[pacotes novos_pacotes].flat_map { |file| YAML.safe_load_file(Rails.root.join("db/seeds/jogo/#{file}.yml")) }.flat_map { |pack| pack["cartas"].to_a.pluck("nome") }
    assert_equal [], Card.where(name: original).where.not(id: open.values.flatten).pluck(:name)
    assert_equal [ "Ms. Dorothy's Special Pack" ], Pack.where.not(id: Pack.on_sale).pluck(:name)
  end

  it "todo pacote do DM e do GX está no arquivo, e o novo tem nome, preço, lugar, regra e de onde vieram as cartas" do
    game = YAML.safe_load_file(Rails.root.join("db/seeds/jogo/novos_pacotes.yml"))
    old = YAML.safe_load_file(Rails.root.join("db/seeds/jogo/pacotes.yml")).pluck("nome") + game.select { |pack| pack["era"] == "gx" }.pluck("nome")
    added = shelf.reject { |row| (old + game.pluck("nome")).include?(row["nome"]) }

    assert_equal [], old - shelf.pluck("nome")
    assert_equal [], added.pluck("nome") & old.map { |name| Pack.title(name) }
    assert_equal [], added.reject { |row| row.values_at("era", "capa", "ordem", "preco", "regra").all? && (row["recebe"] || row["junta"]) }.pluck("nome")
    assert_equal [], shelf.flat_map { |row| row["recebe"].to_a } - old - game.pluck("nome")
    assert_equal shelf.pluck("nome").uniq, shelf.pluck("nome")
  end

  it "toda época abre pacotes por nível, vitória, campeonato, desafios, outro pacote e parte da coleção dela" do
    Catalog::Importer.new.run
    ways = %w[sempre porcentagem_de_pacote nivel vitoria missao desafios porcentagem_da_epoca]
    rules = Pack.on_sale.to_a.group_by(&:era).transform_values { |packs| packs.flat_map { |pack| Pack.rules(pack.availability) } }

    assert_equal VrainsEra.eras(nil).index_with { [] }, VrainsEra.eras(nil).index_with { |era| ways - rules.fetch(era).pluck("regra") }
    assert_equal VrainsEra.eras(nil).index_with { |era| [ era ] }, VrainsEra.eras(nil).index_with { |era| rules.fetch(era).filter_map { |rule| rule["epoca"] }.uniq }
    assert_equal [], VrainsEra.eras(nil).flat_map { |era| rules.fetch(era).filter_map { |rule| rule["personagem"] } - Characters::Roster.trail(era).map(&:id) }
  end

  it "vencer o dono abre um pacote só um degrau mais caro que o de tema, e o de missão do DM e do GX não passa de 150" do
    Catalog::Importer.new.run
    prices = ->(era, rule) { Pack.on_sale.where(era:).select { |pack| Pack.rules(pack.availability).first["regra"] == rule }.map(&:price).uniq.sort }

    assert_equal({ "5ds" => [ 175 ], "zexal" => [ 200 ], "arcv" => [ 225 ] }, %w[5ds zexal arcv].index_with { |era| prices.call(era, "vitoria") })
    assert_equal({ "5ds" => [ 150 ], "zexal" => [ 175 ], "arcv" => [ 200 ] }, %w[5ds zexal arcv].index_with { |era| prices.call(era, "porcentagem_de_pacote") })
    assert_operator ERAS.flat_map { |era| prices.call(era, "missao") + prices.call(era, "desafios") }.max, :<=, 150
    assert_equal({ "Bandeira da Cidade" => 175, "Bandeira de Heartland" => 200, "Bandeira de Maiami" => 225,
                   "Checkered Flag 1" => 250, "Bandeira da Academia 1" => 250, "Checkered Flag 2" => 300, "Bandeira da Academia 2" => 300 },
                 Pack.where("name LIKE 'Checkered%' OR name LIKE 'Bandeira%'").order(:price, :era).pluck(:name, :price).to_h)
  end

  it "a Bandeira das épocas novas junta todas as cartas da época, com a raridade do pacote de cada uma" do
    Catalog::Importer.new.run
    flag = Pack.find_by!(name: "Bandeira de Maiami")
    packs = PackCard.joins(:pack).where(packs: { era: "arcv" }).where.not(pack: flag)

    assert_equal Card.where(era: "arcv").ids.sort, flag.pack_cards.pluck(:card_id).sort
    assert_equal packs.pluck(:card_id, :rarity).sort, flag.pack_cards.pluck(:card_id, :rarity).sort
  end
end
