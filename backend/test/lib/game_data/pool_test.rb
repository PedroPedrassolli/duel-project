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

  it "dá a imagem de cada carta: a do passcode ou a da impressão; carta do anime sem impressão fica sem" do
    _(GameData::Pool.image_codes(seeds)).must_equal [ 200, 500, 700 ]
  end

  it "dá à carta nova um número de imagem a partir de 1 bilhão, que diz ao site onde ela está" do
    GameData::Pool.stubs(:new_cards).returns([ { "passcode" => 16178681 } ])

    _(GameData::Pool.new_image_codes(seeds)).must_equal [ 1_016_178_681 ]
  end

  it "acha a exceção pela chave da carta" do
    exceptions = GameData::Pool.exceptions(seeds)

    _(GameData::Pool.engine_code({ "nome" => "Trap Hole", "passcode" => 200 }, exceptions)).must_equal 200
    _(GameData::Pool.engine_code({ "nome" => "Labyrinth", "numero_interno" => 4 }, exceptions)).must_be_nil
  end

  it "lista as cartas com imagem da Yugipedia: o código da engine, o nome, a página e o texto da época" do
    _(GameData::Pool.yugipedia_cards(seeds)).must_equal [
      { code: 110, name: "Night Assailant", source: 1, kind: "epoca", errata: 77, text: "FLIP: Destroy 1 monster." },
      { code: 900, name: "Clear Wall", source: 3, kind: "yugipedia" }
    ]
  end

  it "não mostra na carta pré-errata a imagem de hoje, que tem outro texto" do
    exceptions = GameData::Pool.exceptions(seeds)
    card = { "nome" => "Night Assailant", "passcode" => 100 }

    _(GameData::Pool.image_code(card, exceptions)).must_equal 110
  end

  it "usa a imagem da tela do jogo na carta do anime e a do código dado na impressão oficial" do
    exceptions = { [ "Clear Wall", nil, 3 ] => { "codigo" => 900, "motivo" => "anime", "imagem" => "tela" },
                   [ "Slifer", nil, nil ] => { "codigo" => 10, "motivo" => "sem_passcode", "imagem" => 10 } }

    _(GameData::Pool.image_code({ "nome" => "Clear Wall", "numero_interno" => 3 }, exceptions)).must_equal 900
    _(GameData::Pool.image_code({ "nome" => "Slifer" }, exceptions)).must_equal 10
    _(GameData::Pool.image_code({ "nome" => "Labyrinth", "numero_interno" => 3 }, {})).must_be_nil
  end
end
