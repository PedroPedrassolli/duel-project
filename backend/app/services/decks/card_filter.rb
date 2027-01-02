module Decks
  class CardFilter
    RACES = [ "Beast-Warrior", "Cyberse", "Winged Beast", "Divine-Beast", "Sea Serpent", "Spellcaster", "Aqua", "Beast", "Dinosaur", "Dragon", "Fairy",
              "Fiend", "Fish", "Insect", "Machine", "Plant", "Psychic", "Pyro", "Reptile", "Rock", "Thunder", "Warrior", "Wyrm", "Zombie" ].freeze
    ATTRIBUTES = %w[DARK EARTH FIRE LIGHT WATER WIND].freeze
    RACE = /\b(?:#{RACES.join("|")})\b/
    ATTRIBUTE = /\b(?:#{ATTRIBUTES.join("|")})\b/
    LEVEL = /\bLevel(?:s? (?:is|are))? (\d+)( or lower| or higher)?/
    QUOTED = /"([^"]+)"/

    attr_reader :names, :races, :attributes, :levels

    def initialize(text)
      @names = text.scan(QUOTED).flatten.uniq
      @races = text.scan(RACE).uniq
      @attributes = text.scan(ATTRIBUTE).uniq
      @levels = levels_in(text)
    end

    def kind_of_monster? = races.any? || attributes.any? || !levels.nil?
    def accepts?(traits) = named?(traits) && (!kind_of_monster? || (traits.monster? && fits?(traits.card)))

    private

    def named?(traits) = names.empty? || names.any? { |name| traits.in_family?(name) }

    def fits?(card)
      (races.empty? || races.include?(card.race)) && (attributes.empty? || attributes.include?(card.card_attribute)) && (levels.nil? || (!card.level.nil? && levels.cover?(card.level)))
    end

    def levels_in(text)
      _all, level, direction = text.match(LEVEL).to_a
      return unless level

      { " or lower" => ..level.to_i, " or higher" => (level.to_i..) }.fetch(direction, level.to_i..level.to_i)
    end
  end
end
