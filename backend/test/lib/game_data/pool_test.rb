require "test_helper"

describe GameData::Pool do
  let(:seeds) { Rails.root.join("test/fixtures/files/catalogo").to_s }

  it "dá o código da engine de cada carta do pool, sem as que saíram e sem repetir" do
    _(GameData::Pool.codes(seeds)).must_equal [ 110, 200, 900, 500, 700 ]
  end

  it "lê o pool inteiro sem o Rails, porque o bin/prune-scripts roda assim ao montar a imagem" do
    command = [ RbConfig.ruby, "-r", Rails.root.join("lib/game_data/pool").to_s, "-e", "puts GameData::Pool.codes(ARGV.first).size", Rails.root.join("db/seeds/jogo").to_s ]
    size = Bundler.with_unbundled_env { IO.popen(command, &:read) }

    _(size.to_i).must_equal GameData::Pool.codes(Rails.root.join("db/seeds/jogo")).size
  end

  it "dá o número e o endereço da imagem de cada carta: a da época na pré-errata e a do código dado na do anime" do
    _(GameData::Pool.pictures(seeds)).must_equal [
      [ 488_584_436, GameData::Pictures.url("NightAssailant-AST-NA-SP-UE.png") ], [ 200, GameData::Pictures.url(200) ],
      [ 300_000_900, GameData::Pictures.url(100_000_900) ], [ 500, GameData::Pictures.url(500) ], [ 700, GameData::Pictures.url(700) ]
    ]
  end

  it "dá à carta nova um número de imagem a partir de 1 bilhão, que diz ao site onde ela está" do
    GameData::Pool.stubs(:new_cards).returns([ { "passcode" => 16178681 } ])

    _(GameData::Pool.new_pictures(seeds)).must_equal [ [ 1_016_178_681, GameData::Pictures.url(16178681) ] ]
  end

  it "usa a carta em HD do artista no lugar do recorte do jogo, como na The Strength" do
    game = Rails.root.join("db/seeds/jogo")
    address = GameData::Pool.artist_pictures(game).fetch("Arcana Force VIII - The Strength")

    _(GameData::Pool.pictures(game)).must_include [ GameData::Pictures.code(address), address ]
  end

  it "acha a exceção pela chave da carta" do
    exceptions = GameData::Pool.exceptions(seeds)

    _(GameData::Pool.engine_code({ "nome" => "Trap Hole", "passcode" => 200 }, exceptions)).must_equal 200
    _(GameData::Pool.engine_code({ "nome" => "Labyrinth", "numero_interno" => 4 }, exceptions)).must_be_nil
  end

  it "não mostra na carta pré-errata a imagem de hoje, que tem outro texto" do
    exceptions = GameData::Pool.exceptions(seeds)
    card = { "nome" => "Night Assailant", "passcode" => 100 }

    _(GameData::Pool.image_code(card, exceptions)).must_equal 488_584_436
  end

  it "usa a impressão oficial na carta que tem uma, e deixa sem imagem a que saiu do jogo" do
    exceptions = { [ "Clear Wall", nil, 3 ] => { "codigo" => 100000164, "motivo" => "anime", "imagem" => 6089145 },
                   [ "Slifer", nil, nil ] => { "codigo" => 10, "motivo" => "sem_passcode", "imagem" => 10 },
                   [ "Tyr", nil, 5 ] => { "codigo" => 501000008, "motivo" => "anime", "imagem" => 501000008, "impressao" => "Tyr-WCPS.png" },
                   [ "Cyril", nil, 6 ] => { "codigo" => 7623640, "motivo" => "usar_oficial", "imagem" => true },
                   [ "Labyrinth", nil, 4 ] => { "motivo" => "tirar_do_pool", "imagem" => false } }

    _(GameData::Pool.image_code({ "nome" => "Clear Wall", "numero_interno" => 3 }, exceptions)).must_equal 6089145
    _(GameData::Pool.image_code({ "nome" => "Slifer" }, exceptions)).must_equal 10
    _(GameData::Pool.image_code({ "nome" => "Tyr", "numero_interno" => 5 }, exceptions)).must_equal GameData::Pictures.code("Tyr-WCPS.png")
    _(GameData::Pool.image_code({ "nome" => "Cyril", "numero_interno" => 6 }, exceptions)).must_equal 7623640
    _(GameData::Pool.image_code({ "nome" => "Labyrinth", "numero_interno" => 4 }, exceptions)).must_be_nil
    _(GameData::Pool.image_code({ "nome" => "Trap Hole", "passcode" => 200 }, exceptions)).must_equal 200
  end
end
