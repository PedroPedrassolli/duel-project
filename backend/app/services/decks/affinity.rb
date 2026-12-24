module Decks
  class Affinity
    NAMED = 10
    FAMILY = 6
    SAME_DECK = 10
    ASKED_FOR = 3
    SAME_RACE = 2
    SAME_ATTRIBUTE = 1
    FUSION_SPELL = 10
    MATERIAL = 6
    OTHER_SCALE = 3
    LOW_SCALE = 4

    def initialize(ready)
      @ready = ready
    end

    def between(one, other)
      named(one, other) + family(one, other) + kind(one, other) + summon(one, other) + summon(other, one) +
        (SAME_DECK * @ready.closeness(one.name, other.name))
    end

    def self.other_scale?(card, other) = card.scale && other.scale && (card.scale > LOW_SCALE) != (other.scale > LOW_SCALE)

    def linked?(one, other) = (named(one, other) + family(one, other)).positive?
    def theme?(seed, other) = linked?(seed, other) || seed.asks_for?(other)

    private

    def named(one, other) = one.names?(other) || other.names?(one) ? NAMED : 0

    def family(one, other)
      one.families.intersect?(other.families) || one.mentions?(other) || other.mentions?(one) ? FAMILY : 0
    end

    def kind(one, other)
      asked = one.asks_for?(other) || other.asks_for?(one) ? ASKED_FOR : 0
      return asked unless one.monster? && other.monster?

      asked + (one.card.race == other.card.race ? SAME_RACE : 0) + (one.card.card_attribute == other.card.card_attribute ? SAME_ATTRIBUTE : 0)
    end

    def summon(target, helper)
      return FUSION_SPELL if target.needs_fusion_spell? && helper.fusion_spell?
      return 0 if helper.extra? || !helper.monster?
      return MATERIAL if material?(target, helper)

      self.class.other_scale?(target.card, helper.card) ? OTHER_SCALE : 0
    end

    def material?(target, helper)
      return helper.card.level == target.card.level if target.type?("Xyz")

      target.type?("Synchro") && helper.type?("Tuner") && helper.card.level.to_i < target.card.level.to_i
    end
  end
end
