require "test_helper"

class Catalog::PacksByEraTest < ActiveSupport::TestCase
  ERAS = %w[dm gx].freeze

  let(:shelf) { YAML.safe_load_file(Rails.root.join("db/seeds/jogo/pacotes_por_epoca.yml")) }
  let(:eras) { Card.pluck(:id, :era).to_h }
  let(:names) { Card.pluck(:id, :name).to_h }

  def chosen_covers
    Pack.on_sale.where.not(era: ERAS).includes(:cards).to_h do |pack|
      [ pack.name, pack.cards.find { |card| card.engine_code == pack.cover_code && card.era == pack.era }&.name ]
    end
  end

  it "cada pacote só tem carta da época dele, com capa própria, e toda carta dos pacotes do jogo sai de algum" do
    Catalog::Importer.new.run
    assert_equal YAML.safe_load_file(Rails.root.join("db/seeds/jogo/capas_dos_pacotes.yml")), chosen_covers
    assert_equal Pack.on_sale.count, Pack.on_sale.distinct.count(:cover_code)
    open = Pack.on_sale.where(era: ERAS).order(:position, :id).to_h { |pack| [ pack, pack.pack_cards.pluck(:card_id) ] }

    assert_equal({ "dm" => 41, "gx" => 38 }, open.keys.map(&:era).tally)
    assert_equal [], open.flat_map { |pack, cards| cards.reject { |id| eras.fetch(id) == pack.era }.map { |id| [ pack.name, names.fetch(id) ] } }

    covers = open.to_h { |pack, cards| [ pack.name, cards.find { |id| names.fetch(id) == shelf.find { |row| row["nome"] == pack.name }["capa"] } ] }
    assert_equal [], covers.select { |_name, card_id| card_id.nil? }.keys
    assert_equal covers.values.uniq, covers.values
    assert_equal open.keys.to_h { |pack| [ pack.name, pack.cover_code ] }, covers.transform_values { |id| Card.find(id).engine_code }

    original = %w[pacotes novos_pacotes].flat_map { |file| YAML.safe_load_file(Rails.root.join("db/seeds/jogo/#{file}.yml")) }.flat_map { |pack| pack["cartas"].to_a.pluck("nome") }
    assert_equal [], Card.where(era: ERAS, name: original).where.not(id: open.values.flatten).pluck(:name)
    assert_equal [ "Ms. Dorothy's Special Pack" ], Pack.where.not(id: Pack.on_sale).pluck(:name)
  end

  it "todo pacote do DM e do GX está no arquivo, e o novo tem nome, preço, lugar, regra e de onde vieram as cartas" do
    old = YAML.safe_load_file(Rails.root.join("db/seeds/jogo/pacotes.yml")).pluck("nome") + YAML.safe_load_file(Rails.root.join("db/seeds/jogo/novos_pacotes.yml")).select { |pack| pack["era"] == "gx" }.pluck("nome")
    others = YAML.safe_load_file(Rails.root.join("db/seeds/jogo/novos_pacotes.yml")).pluck("nome") - old
    added = shelf.reject { |row| old.include?(row["nome"]) }

    assert_equal [], old - shelf.pluck("nome")
    assert_equal [], added.pluck("nome") & (others + old.map { |name| Pack.title(name) })
    assert_equal [], added.reject { |row| row.values_at("era", "capa", "ordem", "preco", "regra", "recebe").all? }.pluck("nome")
    assert_equal [], shelf.flat_map { |row| row["recebe"].to_a } - old
    assert_equal shelf.pluck("nome").uniq, shelf.pluck("nome")
  end

  it "vencer o dono abre um pacote só um degrau mais caro que o de tema, e o de missão do DM e do GX não passa de 150" do
    Catalog::Importer.new.run
    prices = ->(era, rule) { Pack.on_sale.where(era:).select { |pack| pack.availability["regra"] == rule }.map(&:price).uniq.sort }

    assert_equal({ "5ds" => [ 175 ], "zexal" => [ 200 ], "arcv" => [ 225 ] }, %w[5ds zexal arcv].index_with { |era| prices.call(era, "vitoria") })
    assert_equal({ "5ds" => [ 150 ], "zexal" => [ 175 ], "arcv" => [ 200 ] }, %w[5ds zexal arcv].index_with { |era| prices.call(era, "porcentagem_de_pacote") })
    assert_operator ERAS.flat_map { |era| prices.call(era, "missao") + prices.call(era, "desafios") }.max, :<=, 150
    assert_equal({ "Checkered Flag 1" => 250, "Bandeira da Academia 1" => 250, "Checkered Flag 2" => 300, "Bandeira da Academia 2" => 300 },
                 Pack.where("name LIKE 'Checkered%' OR name LIKE 'Bandeira%'").order(:price, :era).pluck(:name, :price).to_h)
  end
end
