require "test_helper"

class Catalog::SnapshotTest < ActiveSupport::TestCase
  include CatalogFixture

  CATALOG = Rails.root.join("test/fixtures/files/catalogo")

  before { load_catalog }

  it "sem mudança no banco, fica com o mesmo catálogo, por mais tempo que passe" do
    first = Catalog::Snapshot.current

    travel 2.hours do
      _(Catalog::Snapshot.current).must_be_same_as first
    end
  end

  it "remonta depois de uma importação, conferindo no máximo a cada 30 s" do
    first = Catalog::Snapshot.current
    travel 1.second
    Card.find_by!(engine_code: 200).update!(name: "Trap Hole Renamed")
    Catalog::BanlistImport.new(CATALOG).call

    _(Catalog::Snapshot.current).must_be_same_as first
    travel 31.seconds do
      _(Catalog::Snapshot.current).wont_be_same_as first
      _(Catalog::Snapshot.current.search(q: "renamed").pluck(:name)).must_equal [ "Trap Hole Renamed" ]
      _(Catalog::Snapshot.current.version).wont_equal first.version
    end
  end

  it "toda importação conta como mudança, mesmo com os mesmos dados" do
    before = Catalog::Snapshot.stamp
    Catalog::Importer.new(CATALOG).run

    _(Catalog::Snapshot.stamp).must_be :>, before
  end

  it "filtra e ordena por Nível contando o número de Link, que não é Nível" do
    Card.find_by!(engine_code: 500).update!(level: nil, link: 4, arrows: 0x1ef)
    Catalog::Snapshot.reset!
    snapshot = Catalog::Snapshot.current

    _(snapshot.search(level: "4").map { |card| card.slice(:name, :level, :link, :arrows) }).must_equal [ { name: "Ancient Gear", link: 4, arrows: 0x1ef }, { name: "Cyril", level: 4 } ]
    _(snapshot.search(sort: "level", order: "asc").pluck(:name).first(3)).must_equal [ "Night Assailant", "Ancient Gear", "Cyril" ]
  end

  it "a versão é a mesma em todo servidor: não depende da ordem em que o banco guardou as linhas" do
    version = Catalog::Snapshot.current.version
    [ PackCard, BanlistEntry ].each { |rows| rows.order(id: :desc).each(&:touch) }
    Catalog::Snapshot.reset!

    _(Catalog::Snapshot.current.version).must_equal version
  end

  it "sem banlist no banco, monta o catálogo do mesmo jeito" do
    BanlistEntry.delete_all
    Catalog::Snapshot.reset!

    _(Catalog::Snapshot.current.search({}).size).must_equal Card.count
  end

  it "confere a mudança sem ler as tabelas grandes do catálogo" do
    assert_queries_count(1) { assert_no_queries_match(/"(cards|packs|pack_cards)"/) { Catalog::Snapshot.stamp } }
  end

  it "a busca de carta pelo nome, que várias telas fazem, tem índice" do
    _(Card.connection.index_exists?(:cards, :name)).must_equal true
  end

  it "o aquecimento monta o catálogo antes do primeiro pedido, e um erro só vai para o log" do
    Catalog::Snapshot.warm_up
    _(Catalog::Snapshot.instance_variable_get(:@current).keys).must_equal [ false ]

    Catalog::Snapshot.reset!
    Catalog::Snapshot.stubs(:stamp).raises(ActiveRecord::ConnectionNotEstablished, "sem banco")
    Rails.logger.expects(:warn).with("O catálogo não aqueceu: ActiveRecord::ConnectionNotEstablished: sem banco")
    Catalog::Snapshot.warm_up
    _(Catalog::Snapshot.instance_variable_get(:@current)).must_be_empty
  end
end
