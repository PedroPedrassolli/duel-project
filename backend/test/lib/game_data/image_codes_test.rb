require "test_helper"
require "open3"

describe "bin/image-codes" do
  def list(*options) = Open3.capture2e("bundle", "exec", "bin/image-codes", *options, chdir: Rails.root.to_s)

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

  it "lista à parte as imagens das cartas novas, que ficam no outro site" do
    output, status = list("--novas")
    codes = output.lines.map { |line| line.split("\t").first.to_i }

    _(status.success?).must_equal true, output
    _(codes.size).must_equal GameData::Pool.new_cards(Rails.root.join("db/seeds/jogo")).size
    _(codes.min).must_be :>, GameData::Pictures::NEW
  end

  it "lista o número, o nome e o texto das fichas que o workflow monta" do
    output, status = list("--montar")

    _(status.success?).must_equal true, output
    _(output.lines.map { |line| line.chomp.split("\t").size }.uniq).must_equal [ 3 ]
    _(output.lines.size).must_equal GameData::Tokens.drawings(Rails.root.join("db/seeds/jogo")).size
  end
end
