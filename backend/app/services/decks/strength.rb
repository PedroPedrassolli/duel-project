module Decks
  module Strength
    FILE = Rails.root.join("db/seeds/jogo/forca_das_cartas.yml")
    QUALITY = 0.4

    module_function

    def of(traits) = measured.fetch(traits.name) { QUALITY * traits.quality }
    def measured = @measured ||= YAML.safe_load_file(FILE).freeze
  end
end
