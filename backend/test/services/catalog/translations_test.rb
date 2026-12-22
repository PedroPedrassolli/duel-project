require "test_helper"

class Catalog::TranslationsTest < ActiveSupport::TestCase
  MISSING_IN_NEW_ERAS = 868

  it "dá texto em português a toda carta do pool, oficial ou nosso, e usa toda tradução nossa; nas novas eras, o que falta só pode diminuir" do
    Catalog::Importer.new.run

    _(Card.where(text_pt: nil, upcoming: false).pluck(:name)).must_be_empty
    _(Card.where(text_pt: nil).count).must_be :<=, MISSING_IN_NEW_ERAS
    _(Card.where(text_pt_unofficial: true).count).must_equal YAML.safe_load_file(Rails.root.join("db/seeds/jogo/traducoes.yml")).size
  end
end
