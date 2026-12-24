module Decks
  class StrongThemes
    FILE = Rails.root.join("db/seeds/jogo/temas_fortes.yml")

    def self.families = @families ||= YAML.safe_load_file(FILE).values.freeze
  end
end
