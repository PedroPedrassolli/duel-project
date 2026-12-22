require "test_helper"

class Catalog::TranslationsTest < ActiveSupport::TestCase
  let(:translations) { YAML.safe_load_file(Rails.root.join("db/seeds/jogo/traducoes.yml")) }

  it "dá texto em português a toda carta, de todas as épocas, oficial ou nosso, e usa toda tradução nossa" do
    Catalog::Importer.new.run

    _(Card.where(text_pt: nil).pluck(:name)).must_be_empty
    _(Card.where(text_pt_unofficial: true).count).must_equal translations.size
  end

  it "guarda na tradução os mesmos números do inglês: ATK, DEF, PV e dano" do
    different = translations.reject { |item| numbers(item["texto"]) == numbers(item["texto_pt"]) }

    _(different.pluck("nome")).must_be_empty
  end

  it "traduz cada carta uma vez só" do
    _(translations.pluck("nome").tally.select { |_name, times| times > 1 }).must_be_empty
  end

  def numbers(text) = text.gsub(/"[^"]*"/, "").scan(/\d{2,}/).sort
end
