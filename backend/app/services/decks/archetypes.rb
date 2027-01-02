module Decks
  module Archetypes
    FILE = Rails.root.join("db/seeds/jogo/arquetipos.yml")

    module_function

    def all = @all ||= YAML.safe_load_file(FILE).freeze
    def played(names, families, eras, races: [])
      all.select { |archetype| [ nil, *eras ].include?(archetype["epoca"]) && played?(archetype, names, families, races) }
    end

    def cards(archetypes) = archetypes.flat_map { |archetype| archetype["centrais"] + archetype["extra"].to_a }.to_set
    def center(...) = cards(played(...))

    def played?(archetype, names, families, races)
      return true if families.empty? && races.include?(archetype["raca"])

      archetype["codigos"].any? ? FamilyCodes.include?(archetype["codigos"], families) : archetype["centrais"].intersect?(names)
    end
  end
end
