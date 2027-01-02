require "test_helper"
require "open3"

describe "bin/image-codes" do
  def list(*options) = Open3.capture2e("bundle", "exec", "bin/image-codes", *options, chdir: Rails.root.to_s)

  def tokens_in_play
    engine = Rails.root.join("vendor/engine")
    scripts = GameData::Auxiliary.paths(engine.join("CardScripts").to_s)
    creators = GameData::Pool.codes(Rails.root.join("db/seeds/jogo")).select { |code| scripts[code] && File.binread(scripts[code]).include?("CreateToken") }
    found = Duel::CardDatabase::DEFAULT_FILES.flat_map do |file|
      GameData::Auxiliary.codes(scripts: engine.join("CardScripts").to_s, database: engine.join("BabelCDB", file).to_s, pool: creators)
    end
    found.select { |code| Duel::Engine.cards.find(code).type.anybits?(Duel::CardSummary::TOKEN) }
  end

  it "lista, fora do Rails, o número e o endereço da imagem de cada carta, ficha e carta citada, sem repetir" do
    output, status = list
    codes = output.lines.map { |line| line.split("\t").first.to_i }

    _(status.success?).must_equal true, output
    _(output.lines.reject { |line| line.match?(%r{\A\d+\thttps://(images\.ygoprodeck|img\.yugipedia|images-wixmp-\w+\.wixmp)\.com/\S+\.(jpg|png)(\?token=\S+)?\n\z}) }.size).must_equal 0
    _(codes.uniq.size).must_equal codes.size
    _(codes).must_include 73915052
    _(codes).must_include GameData::Pictures.code("MachineToken-MADU-EN-VG-artwork.png")
    _(codes).wont_include 42427231
    _(codes.max).must_be :<, GameData::Pictures::NEW
  end

  it "tem a imagem de toda ficha que alguma carta do jogo cria, que é a mesma que o duelo pede" do
    listed = list.first.lines.map(&:to_i)
    images = tokens_in_play.index_with { |code| Duel::CardSummary.call(code)[:image] }

    _(images.size).must_be :>, 130
    _(images.keys).must_include 100000082
    _(images.reject { |_code, image| listed.include?(image) }).must_be_empty
  end

  it "põe as imagens do VRAINS no primeiro site, e nenhum dos dois passa dos 20 mil arquivos do plano grátis" do
    sites = [ list, list("--novas") ].map { |output, _status| output.lines.map(&:to_i) }
    vrains = YAML.safe_load_file(Rails.root.join("db/seeds/jogo/vrains.yml")).pluck("passcode")

    _(vrains - sites.first).must_be_empty
    _(sites.map { |codes| codes.size * 3 + 5 }.max).must_be :<, 20_000
  end

  it "lista à parte as imagens das cartas novas, que ficam no outro site" do
    output, status = list("--novas")
    codes = output.lines.map { |line| line.split("\t").first.to_i }

    _(status.success?).must_equal true, output
    _(codes.size).must_equal GameData::Pool.new_cards(Rails.root.join("db/seeds/jogo")).count { |card| card["era"] != "vrains" }
    _(codes.min).must_be :>, GameData::Pictures::NEW
  end

  it "lista o número, o nome e o texto das fichas que o workflow monta" do
    output, status = list("--montar")

    _(status.success?).must_equal true, output
    _(output.lines.map { |line| line.chomp.split("\t").size }.uniq).must_equal [ 3 ]
    _(output.lines.size).must_equal GameData::Tokens.drawings(Rails.root.join("db/seeds/jogo")).size
  end
end
