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

  it "acha a ficha pelo número da carta mais um, que é como o script escreve" do
    texts = Object.new
    texts.define_singleton_method(:token) { |_code| nil }

    _(GameData::Portuguese.new([ 15590355 ], texts:).missing_tokens).must_equal [ 15590356 ]
  end

  describe "o que a mesa pergunta pela regra, e não pela carta" do
    let(:folder) { GameData::Portuguese::FOLDER }
    let(:scripts) do
      codes.filter_map { |code| GameData::Portuguese::SCRIPTS.map { |name| folder.join(name, "c#{code}.lua") }.find(&:exist?)&.read }
    end
    let(:shown) { Rails.root.join("../frontend/src/duel/hints.ts").read.scan(/^\s+(\d+):/).flatten }

    it "todo pedido de escolha que os scripts usam tem texto na mesa" do
      hints = folder.join("constant.lua").read.scan(/^(HINTMSG_\w+)\s*=\s*(\d+)/).to_h
      used = scripts.flat_map { |script| script.scan(/HINTMSG_\w+/) }.uniq

      _(used.size).must_be :>, 30
      _(used.reject { |name| shown.include?(hints.fetch(name)) }).must_be_empty
    end

    it "toda frase que o script pede pelo número tem português" do
      used = scripts.flat_map { |script| script.scan(/(?:SetDescription\(|YesNo\([^\n]*,)(\d{2,4})\)/) }.flatten.uniq

      _(used.size).must_be :>, 30
      _(used - shown - Duel::LastingEffects::TEXTS.keys.map(&:to_s)).must_be_empty
    end
  end
end
