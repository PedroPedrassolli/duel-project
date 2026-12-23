module Decks
  class Traits
    RACES = [ "Beast-Warrior", "Winged Beast", "Divine-Beast", "Sea Serpent", "Spellcaster", "Aqua", "Beast", "Dinosaur", "Dragon", "Fairy",
              "Fiend", "Fish", "Insect", "Machine", "Plant", "Psychic", "Pyro", "Reptile", "Rock", "Thunder", "Warrior", "Wyrm", "Zombie" ].freeze
    ATTRIBUTES = %w[DARK EARTH FIRE LIGHT WATER WIND].freeze
    RACE = /\b(?:#{RACES.join("|")})\b/
    ATTRIBUTE = /\b(?:#{ATTRIBUTES.join("|")})\b/
    QUOTED = /"([^"]+)"/
    TOKEN = /tokens?\z/i
    WINS = /win the Duel/i
    WITHOUT_FUSION_SPELL = /not use "Polymerization"/
    AGAINST = /opponent|destroy|cannot|negate|except/i
    KINDS = { "Ritual" => /Ritual (?:Monster|Spell|Summon)/, "Fusion" => /Fusion/, "Synchro" => /Synchro/, "Xyz" => /Xyz/, "Pendulum" => /Pendulum/,
              "Toon" => /Toon/, "Union" => /Union/, "Gemini" => /Gemini/, "Spirit" => /Spirit monster/, "Tuner" => /\bTuner/, "Field" => /Field Spell/ }.freeze
    SENTENCE = /(?<=[.;:])\s/
    FAMILY = 0xfff
    MANY = 2

    attr_reader :card, :quoted, :families, :races, :attributes, :kinds, :materials

    def self.of(cards)
      database = Duel::Engine.cards
      cards.map { |card| new(card, database.find(card.engine_code)&.setcodes.to_a) }
    end

    def initialize(card, setcodes)
      @card = card
      @families = setcodes.map { |code| code & FAMILY }.uniq
      text = card.text.to_s.sub(WITHOUT_FUSION_SPELL, "")
      @quoted = text.scan(QUOTED).flatten.uniq.reject { |term| term == card.name || term.match?(TOKEN) }
      helped = text.gsub(QUOTED, "").split(SENTENCE).grep_v(AGAINST).join(" ")
      @races = few(helped.scan(RACE))
      @attributes = few(helped.scan(ATTRIBUTE))
      @kinds = KINDS.select { |_kind, pattern| helped.match?(pattern) }.keys
      @materials = text.lines.first.to_s if extra?
    end

    def few(terms) = terms.uniq.size > MANY ? [] : terms.uniq
    def name = card.name
    def kind = card.card_type
    def era = Card::ERAS.index(card.era)
    def monster? = kind == "Monster"
    def extra? = card.monster_types.intersect?(Validator::EXTRA_DECK_TYPES)
    def section = extra? ? "extra" : "main"
    def type?(type) = card.monster_types.include?(type)
    def kind?(kind) = type?(kind) || card.property == kind
    def quality = @quality ||= Quality.of(card)
    def tribute? = Quality.tribute?(card)
    def fusion_spell? = !monster? && card.text.to_s.include?("Fusion Summon")
    def needs_fusion_spell? = type?("Fusion") && !card.text.to_s.match?(WITHOUT_FUSION_SPELL)

    def ritual? = type?("Ritual") || card.property == "Ritual"
    def partner?(other) = extra? ? materials.include?(%("#{other.name}")) : ritual? && other.ritual? && (names?(other) || other.names?(self))
    def wins_with?(other) = card.text.to_s.match?(WINS) && mentions?(other)
    def names?(other) = quoted.include?(other.name)
    def mentions?(other) = quoted.any? { |term| term == other.name || (term.length > 2 && other.name.include?(term)) }
    def asks_for?(other) = other.monster? && (races.include?(other.card.race) || attributes.include?(other.card.card_attribute))
  end
end
