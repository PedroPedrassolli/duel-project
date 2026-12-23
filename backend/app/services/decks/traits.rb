module Decks
  class Traits
    RACES = [ "Beast-Warrior", "Winged Beast", "Divine-Beast", "Sea Serpent", "Spellcaster", "Aqua", "Beast", "Dinosaur", "Dragon", "Fairy",
              "Fiend", "Fish", "Insect", "Machine", "Plant", "Psychic", "Pyro", "Reptile", "Rock", "Thunder", "Warrior", "Wyrm", "Zombie" ].freeze
    ATTRIBUTES = %w[DARK EARTH FIRE LIGHT WATER WIND].freeze
    RACE = /\b(?:#{RACES.join("|")})\b/
    ATTRIBUTE = /\b(?:#{ATTRIBUTES.join("|")})\b/
    QUOTED = /"([^"]+)"/
    WITHOUT_FUSION_SPELL = /not use "Polymerization"/
    AGAINST = /opponent|destroy|cannot|negate|except/i
    FAMILY_MASK = 0xfff

    attr_reader :card, :quoted, :families, :races, :attributes, :materials

    def self.of(cards)
      database = Duel::Engine.cards
      cards.map { |card| new(card, database.find(card.engine_code)&.setcodes.to_a) }
    end

    def initialize(card, setcodes)
      @card = card
      @families = setcodes.map { |code| code & FAMILY_MASK }.uniq
      text = card.text.to_s.sub(WITHOUT_FUSION_SPELL, "")
      @quoted = text.scan(QUOTED).flatten.uniq.reject { |term| term == card.name || term.match?(/tokens?\z/i) }
      helped = text.gsub(QUOTED, "").split(/(?<=[.;:])\s/).grep_v(AGAINST).join(" ")
      @races = helped.scan(RACE).uniq
      @attributes = helped.scan(ATTRIBUTE).uniq
      @materials = text.lines.first.to_s if extra?
    end

    def name = card.name
    def monster? = card.card_type == "Monster"
    def extra? = card.monster_types.intersect?(Validator::EXTRA_DECK_TYPES)
    def section = extra? ? "extra" : "main"
    def type?(type) = card.monster_types.include?(type)
    def high_level? = monster? && !extra? && !Quality.easy_to_summon?(card)
    def quality = @quality ||= Quality.of(card)
    def fusion_spell? = !monster? && card.text.to_s.include?("Fusion Summon")
    def needs_fusion_spell? = type?("Fusion") && !card.text.to_s.match?(WITHOUT_FUSION_SPELL)

    def mentions?(other) = quoted.any? { |term| term == other.name || (term.length > 2 && other.name.include?(term)) }
    def names?(other) = quoted.include?(other.name)
    def asks_for?(other) = other.monster? && (races.include?(other.card.race) || attributes.include?(other.card.card_attribute))
  end
end
