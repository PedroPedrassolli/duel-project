require "test_helper"

describe GameData::Tokens do
  let(:seeds) { Rails.root.join("db/seeds/jogo").to_s }
  let(:rows) { { 10 => { "nome" => "Ficha A", "imagem" => "A.png" }, 11 => { "nome" => "Ficha A" }, 20 => { "nome" => "Ficha B", "arte" => "B.png" }, 30 => { "nome" => "Ficha C" } } }

  it "usa a imagem da ficha, a da ficha original ou o próprio código, nesta ordem" do
    _(GameData::Tokens.image_source(rows, 10)).must_equal "A.png"
    _(GameData::Tokens.image_source(rows, 11, 10)).must_equal "A.png"
    _(GameData::Tokens.image_source(rows, 12, 10)).must_equal "A.png"
    _(GameData::Tokens.image_source(rows, 20)).must_equal "B.png"
    _(GameData::Tokens.image_source(rows, 30)).must_equal 30
    _(GameData::Tokens.image_source(rows, 99)).must_equal 99
  end

  it "manda montar com nome e texto em português só a ficha que tem apenas o desenho" do
    drawings = GameData::Tokens.drawings(seeds)

    _(drawings).must_include [ GameData::Pictures.code("MachineToken-MADU-EN-VG-artwork.png"), "Ficha de Máquina", "Invocada por Invocação-Especial pelo efeito de \"Division\"." ]
    _(drawings.flatten.grep(/[\t\n]/)).must_be_empty
    _(drawings.map(&:first) - GameData::Tokens.pictures(seeds).map(&:first)).must_be_empty
  end

  it "cada ficha tem uma imagem ou um desenho, nunca os dois, e nenhuma carta usa o número dela" do
    tokens = GameData::Tokens.rows(seeds).values
    pictures = GameData::Tokens.pictures(seeds).map(&:first)

    _(tokens.select { |token| token["imagem"] && token["arte"] }).must_be_empty
    _(pictures.uniq.size).must_equal pictures.size
    _(pictures & GameData::Pool.pictures(seeds).map(&:first)).must_be_empty
  end

  it "as fichas que o YGOPRODeck não tem mostram a carta montada" do
    missing = [ 18905770, 42427231, 52768391, 53770667, 88477150 ]

    _(missing - GameData::Tokens.redrawn(seeds)).must_be_empty
  end
end
