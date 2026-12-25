module Decks
  module Strength
    FOLDER = Rails.root.join("db/seeds/jogo")
    QUALITY = 0.4

    module_function

    def of(traits, pendulum: false) = (in_pendulum[traits.name] if pendulum) || measured.fetch(traits.name) { QUALITY * traits.quality }
    def measured = @measured ||= YAML.safe_load_file(FOLDER.join("forca_das_cartas.yml")).freeze
    def in_pendulum = @in_pendulum ||= YAML.safe_load_file(FOLDER.join("forca_no_pendulo.yml")).freeze
  end
end
