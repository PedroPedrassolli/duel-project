module Decks
  class Staples
    FILE = Rails.root.join("db/seeds/jogo/cartas_coringa.yml")

    def self.points = @points ||= YAML.safe_load_file(FILE).freeze
  end
end
