require "test_helper"

class Duel::ScriptLibraryTest < ActiveSupport::TestCase
  subject { Duel::ScriptLibrary.default }

  describe "#read" do
    it "acha os scripts da raiz" do
      assert_match(/Duel/, subject.read("utility.lua"))
    end

    it "acha o script de uma carta de efeito" do
      assert_match(/c26202165|s,id/, subject.read("c26202165.lua"))
    end

    it "devolve nil para carta sem script (monstro Normal)" do
      assert_nil subject.read("c46986414.lua")
    end

    it "guarda o conteúdo depois da primeira leitura" do
      first = subject.read("constant.lua")
      assert_same first, subject.read("./constant.lua")
    end

    let(:replaced) { Duel::ScriptLibrary::FIXES.select { |_file, fix| fix["troca"] } }

    def original(file) = Dir[Rails.root.join("vendor/engine/CardScripts/{,*/}#{file}")].map { |path| File.binread(path) }.first

    Duel::ScriptLibrary::FIXES.select { |_file, fix| fix["antes_de"] }.each do |file, fix|
      it "corrige o script da carta #{fix["carta"]} num lugar só" do
        assert_equal 1, original(file).scan(fix["antes_de"]).size
        assert_includes subject.read(file), "#{fix["inclui"]} #{fix["antes_de"]}"
      end
    end

    it "troca, em todo o script, a carta do anime pela que o jogo tem" do
      pool = GameData::Pool.codes(Rails.root.join("db/seeds/jogo"))

      assert_equal 3, replaced.size
      replaced.each do |file, fix|
        assert_operator original(file).scan(fix["troca"]).size, :>, 1
        assert_not_includes subject.read(file), fix["troca"]
        assert_includes pool, fix["por"].to_i
      end
    end

    it "nenhuma carta do jogo procura a versão do anime de uma carta que o jogo tem com outro número" do
      pool = GameData::Pool.codes(Rails.root.join("db/seeds/jogo"))
      names = pool.group_by { |code| Duel::Engine.cards.texts(code)&.first }
      lost = pool.select do |code|
        wanted = subject.read("c#{code}.lua").to_s.scan(/IsCode\((\d{9})\)/).flatten.map(&:to_i).uniq - pool
        wanted.any? { |other| names.key?(Duel::Engine.cards.texts(other)&.first.to_s.sub(/ \((VG|Anime)\)\z/, "")) }
      end

      assert_empty lost
    end
  end
end
