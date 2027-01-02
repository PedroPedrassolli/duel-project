module Decks
  module Archetypes
    FILE = Rails.root.join("db/seeds/jogo/arquetipos.yml")

    module_function

    def all = @all ||= YAML.safe_load_file(FILE).freeze
    def center(names, families, eras)
      all.select { |archetype| [ nil, *eras ].include?(archetype["epoca"]) && played?(archetype, names, families) }.flat_map { |archetype| archetype["centrais"] }.to_set
    end

    def played?(archetype, names, families)
      return FamilyCodes.include?(archetype["codigos"], families) if archetype["codigos"].any?

      archetype["centrais"].intersect?(names)
    end
  end
end
