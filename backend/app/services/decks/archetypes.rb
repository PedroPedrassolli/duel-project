module Decks
  module Archetypes
    FILE = Rails.root.join("db/seeds/jogo/arquetipos.yml")

    module_function

    def all = @all ||= YAML.safe_load_file(FILE).freeze
    def center(names, families) = all.select { |archetype| played?(archetype, names, families) }.flat_map { |archetype| archetype["centrais"] }.to_set

    def played?(archetype, names, families)
      return FamilyCodes.include?(archetype["codigos"], families) if archetype["codigos"].any?

      archetype["centrais"].intersect?(names)
    end
  end
end
