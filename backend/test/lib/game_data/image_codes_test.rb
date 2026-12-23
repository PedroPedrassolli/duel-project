require "test_helper"
require "open3"

describe "bin/image-codes" do
  def list(*options) = Open3.capture2e("bundle", "exec", "bin/image-codes", *options, chdir: Rails.root.to_s)

  it "lista, fora do Rails, o número e o endereço da imagem de cada carta, ficha e carta citada, sem repetir" do
    output, status = list
    codes = output.lines.map { |line| line.split("\t").first.to_i }

    _(status.success?).must_equal true, output
    _(output.lines.reject { |line| line.match?(%r{\A\d+\thttps://(images\.ygoprodeck|img\.yugipedia)\.com/\S+\.(jpg|png)\n\z}) }).must_be_empty
    _(codes.uniq.size).must_equal codes.size
    _(codes).must_include 73915052
    _(codes.max).must_be :<, GameData::Pictures::NEW
  end

  it "lista à parte as imagens das cartas novas, que ficam no outro site" do
    output, status = list("--novas")
    codes = output.lines.map { |line| line.split("\t").first.to_i }

    _(status.success?).must_equal true, output
    _(codes.size).must_equal GameData::Pool.new_cards(Rails.root.join("db/seeds/jogo")).size
    _(codes.min).must_be :>, GameData::Pictures::NEW
  end

  it "lista à parte as cartas que só têm o recorte do jogo, para o workflow não recusar a imagem delas" do
    output, status = list("--sem-hd")

    _(status.success?).must_equal true, output
    _(output.lines.map(&:to_i)).must_include 300000105
    _(output.lines.size).must_equal YAML.safe_load_file(Rails.root.join("db/seeds/jogo/sem_hd.yml")).size
  end
end
