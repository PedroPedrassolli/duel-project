require "test_helper"

class Catalog::TranslationsTest < ActiveSupport::TestCase
  let(:translations) { YAML.safe_load_file(Rails.root.join("db/seeds/jogo/traducoes.yml")) }

  it "dá nome e texto em português a toda carta, de todas as épocas, oficial ou nosso, e usa toda tradução nossa" do
    Catalog::Importer.new.run

    _(Card.where(name_pt: nil).or(Card.where(text_pt: nil)).pluck(:name)).must_be_empty
    _(quoted_in_english).must_be_empty
    _(Card.where("concat(text_pt, pendulum_text_pt) ~ ?", "Phase|Life Points|Damage Step").pluck(:name)).must_be_empty
    _(Card.where(text_pt_unofficial: true).count).must_equal translations.size
  end

  it "as missões, os desafios e as descrições dos personagens não citam carta pelo nome em inglês" do
    Catalog::Importer.new.run
    names = Card.where("length(name) > 6").pluck(:name, :name_pt).reject { |name, name_pt| name.casecmp?(name_pt) }.map(&:first)
    texts = [ *Economy::Challenges::LIST, *Economy::EraChallenges::LIST ].pluck(:label) + Characters::Roster.all.map(&:description) +
            Economy::Missions.all.map { |mission| mission.values_at("nome", "descricao").join(" ") }

    _(texts.grep(/(?<![\w-])(?:#{Regexp.union(names).source})(?![\w-])/)).must_be_empty
  end

  it "guarda na tradução os mesmos números do inglês: ATK, DEF, PV e dano" do
    different = translations.reject { |item| numbers(item["texto"]) == numbers(item["texto_pt"]) }

    _(different.pluck("nome")).must_be_empty
  end

  it "traduz cada carta uma vez só" do
    _(translations.pluck("nome").tally.select { |_name, times| times > 1 }).must_be_empty
  end

  def quoted_in_english
    names = Card.pluck(:name, :name_pt).reject { |name, name_pt| name.casecmp?(name_pt) }.to_set { |name, _| name.downcase }
    Card.pluck(:name, :text_pt, :pendulum_text_pt).select do |_name, *texts|
      texts.compact.join(" ").scan(/"([^"]+)"/).flatten.any? { |quoted| names.include?(quoted.downcase) }
    end
  end

  def numbers(text) = text.gsub(/"[^"]*"/, "").scan(/\d{2,}/).sort
end
