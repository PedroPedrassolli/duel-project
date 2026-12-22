require "test_helper"

describe GameData::Portuguese do
  let(:codes) { GameData::Pool.codes(Rails.root.join("db/seeds/jogo")) }

  it "toda frase de efeito e toda ficha das cartas do jogo, de todas as épocas, tem português" do
    portuguese = GameData::Portuguese.new(codes)

    _(codes.size).must_be :>, 8_000
    _(portuguese.missing_phrases).must_be_empty
    _(portuguese.missing_tokens).must_be_empty
  end

  it "aponta a frase da própria carta e a que o script pega de outra" do
    phrases = { 26202165 => [ "Own phrase", "" ], 26202166 => [ nil ] }
    database = Object.new
    database.define_singleton_method(:strings) { |code| phrases.fetch(code, [ "Borrowed phrase" ]) }

    _(GameData::Portuguese.new([ 26202165 ], database:).missing_phrases).must_equal [ "Own phrase", "Borrowed phrase" ]
  end

  it "aponta a ficha que o script cria e ninguém traduziu" do
    texts = Object.new
    texts.define_singleton_method(:token) { |code| { "nome" => "Ficha de Ovelha" } if code == 73915052 }

    _(GameData::Portuguese.new([ 73915051, 29843091 ], texts:).missing_tokens).must_equal [ 29843092 ]
  end

  it "todo pedido de escolha que os scripts usam tem texto na mesa" do
    folder = GameData::Portuguese::FOLDER
    hints = folder.join("constant.lua").read.scan(/^(HINTMSG_\w+)\s*=\s*(\d+)/).to_h
    scripts = codes.filter_map { |code| GameData::Portuguese::SCRIPTS.map { |name| folder.join(name, "c#{code}.lua") }.find(&:exist?) }
    used = scripts.flat_map { |file| file.read.scan(/HINTMSG_\w+/) }.uniq
    shown = Rails.root.join("../frontend/src/duel/hints.ts").read.scan(/^\s+(\d+):/).flatten

    _(used.size).must_be :>, 30
    _(used.reject { |name| shown.include?(hints.fetch(name)) }).must_be_empty
  end
end
