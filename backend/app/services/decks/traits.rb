module Decks
  class Traits
    QUOTED = CardFilter::QUOTED
    TOKEN = /tokens?\z/i
    WINS = /\A[^.;]*win the Duel/i
    TOKENS = /\([^)]*ATK[^)]*\)/
    ALSO_CALLED = /\(This card is always treated as [^)]*\)/i
    FUSES = /Fusion Summon 1 (?![^.]*must be)([^.]*?)(?:Fusion Monster|from)/
    RITES = /Ritual Summon ([^.]*?)(?:Ritual Monster|\.)/
    WITHOUT_FUSION_SPELL = /not use "Polymerization"|Special Summoned \(from your Extra Deck\)/
    SUMMONED_BY = /Must (?:first )?be Special Summoned (?:with|by) "([^"]+)"/
    SPECIAL_ONLY = /cannot be Normal Summoned/i
    AGAINST = /opponent|destroy|cannot|negate|except|lose/i
    KINDS = { "Ritual" => /Ritual (?:Monster|Spell|Summon)/, "Fusion" => /Fusion/, "Synchro" => /Synchro/, "Xyz" => /Xyz/, "Pendulum" => /Pendulum/,
              "Toon" => /Toon/, "Union" => /Union/, "Gemini" => /Gemini/, "Spirit" => /Spirit monster/, "Tuner" => /\bTuner/, "Field" => /Field Spell/ }.freeze
    SUMMONS = /Special Summon ([^.;]*?"[^"]+"[^.;]*?) (?:monsters? )?(?:from your (?:hand|Deck)|, from)/
    FORBIDS = /(?:Neither player can|You cannot) (?:Normal or )?Special Summon ([^.]*)/
    SENTENCE = /(?<=[.;:])\s|, also /
    FROM_DECK = /from your Deck/i
    FAMILY = 0xfff
    LOW_SCALE = 4
    MOST_RACES = 4
    MOST_ATTRIBUTES = 2

    attr_reader :card, :quoted, :codes, :families, :kinds, :materials, :from_deck

    def self.of(cards)
      database = Duel::Engine.cards
      cards.map { |card| new(card, database.find(card.engine_code)&.setcodes.to_a) }
    end

    def initialize(card, setcodes)
      @card = card
      @codes = setcodes
      @families = setcodes.map { |code| code & FAMILY }.uniq
      text = card.text.to_s.gsub(WITHOUT_FUSION_SPELL, "").sub(ALSO_CALLED, "").gsub(TOKENS, "")
      @quoted = text.scan(QUOTED).flatten.uniq.reject { |term| term == card.name || term.match?(TOKEN) }
      helped = text.gsub(QUOTED, "").split(SENTENCE).grep_v(AGAINST).join(" ")
      @kinds = KINDS.select { |_kind, pattern| helped.match?(pattern) }.keys
      @helps = CardFilter.new(helped)
      @materials = text.lines.first.to_s if extra?
      @from_deck = text.match?(FROM_DECK)
    end

    def races = @helps.races.size > MOST_RACES ? [] : @helps.races
    def attributes = @helps.attributes.size > MOST_ATTRIBUTES ? [] : @helps.attributes
    def name = card.name
    def kind = card.card_type
    def race = card.race
    def era = Card::ERAS.index(card.era)
    def card? = true
    def monster? = kind == "Monster"
    def support? = !monster?
    def extra? = card.monster_types.intersect?(Validator::EXTRA_DECK_TYPES)
    def section = extra? ? "extra" : "main"
    def type?(type) = card.monster_types.include?(type)
    def kind?(kind) = type?(kind) || card.property == kind
    def tuner? = type?("Tuner")
    def trap? = kind == "Trap"
    def field? = kind == "Spell" && card.property == "Field"
    def equip? = card.property == "Equip"
    def quality = @quality ||= Quality.of(card)
    def tribute? = !ritual? && Quality.tribute?(card)
    def ritual_monster? = type?("Ritual")
    def fusion_spell? = !monster? && card.text.to_s.match?(FUSES)

    def fuses = @fuses ||= CardFilter.new(card.text.to_s[FUSES, 1].to_s)
    def fuses?(fusion) = fuses.accepts?(fusion)

    def needs_fusion_spell? = type?("Fusion") && summoned_by.nil? && !card.text.to_s.match?(WITHOUT_FUSION_SPELL)
    def summoned_by = card.text.to_s[SUMMONED_BY, 1]

    def ritual? = type?("Ritual") || card.property == "Ritual"
    def partner?(other) = ritual? && other.ritual? && monster? != other.monster? && (names?(other) || other.names?(self) || summons_ritual?(other) || other.summons_ritual?(self))

    def summons_ritual?(monster)
      which = card.text.to_s[RITES, 1]
      !monster? && !which.nil? && CardFilter.new(which).accepts?(monster)
    end

    def cites?(other) = mentions?(other) || other.mentions?(self)
    def same_family?(other) = codes.intersect?(other.codes)
    def related?(other) = families.intersect?(other.families)
    def other_scale?(other) = card.scale && other.card.scale && (card.scale > LOW_SCALE) != (other.card.scale > LOW_SCALE)
    def wins_with?(other) = card.text.to_s.match?(WINS) && mentions?(other)
    def needs_all? = extra? || type?("Ritual") || (monster? && card.text.to_s.match?(SPECIAL_ONLY))
    def needed
      return materials.scan(QUOTED).flatten if extra?

      monster? && !needs_all? ? [] : quoted
    end
    def missing?(others) = !extra? && needs_all? && quoted.any? { |term| others.none? { |other| other.name.include?(term) } }
    def stuck?(others)
      return others.none? { |other| partner?(other) } if ritual?
      return quoted.any? && others.none? { |other| mentions?(other) } unless monster?

      summoned_by ? others.none? { |other| other.name == summoned_by } : missing?(others)
    end

    def names?(other) = quoted.include?(other.name)
    def mentions?(other) = quoted.any? { |term| term == other.name || (term.length > 2 && other.name.include?(term)) }

    def asks_for_kind? = races.any? || attributes.any?
    def picky? = asks_for_kind? || levels?
    def levels? = !monster? && !@helps.levels.nil? && !kinds.intersect?(Validator::EXTRA_DECK_TYPES)
    def forbids?(other) = other.needs_all? && card.text.to_s.scan(FORBIDS).flatten.any? { |phrase| !phrase.match?(/except|the turn/) && CardFilter.new(phrase).accepts?(other) }
    def summons?(other) = summoning.any? { |filter| filter.accepts?(other) }
    def summoning = @summoning ||= card.text.to_s.scan(SUMMONS).flatten.map { |phrase| CardFilter.new(phrase) }

    def wants?(other)
      return false unless picky? && other.monster? && (!levels? || @helps.levels.cover?(other.card.level.to_i))

      (races.empty? || races.include?(other.card.race)) && (attributes.empty? || attributes.include?(other.card.card_attribute))
    end
  end
end
