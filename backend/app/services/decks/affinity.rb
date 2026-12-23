module Decks
  class Affinity
    NAMED = 10
    FAMILY = 6
    SAME_DECK = 10
    ASKED_FOR = 3
    SAME_RACE = 2
    SAME_ATTRIBUTE = 1
    MATERIAL = 6
    FUSION_SPELL = 10
    OTHER_SCALE = 3

    def initialize(ready)
      @ready = ready
    end

    def between(one, other)
      named(one, other) + family(one, other) + same_deck(one, other) + kind(one, other) + summon(one, other) + summon(other, one)
    end

    def related?(seed, other) = (named(seed, other) + family(seed, other)).positive? || seed.asks_for?(other)

    private

    def named(one, other) = one.names?(other) || other.names?(one) ? NAMED : 0

    def family(one, other)
      one.families.intersect?(other.families) || one.mentions?(other) || other.mentions?(one) ? FAMILY : 0
    end

    def same_deck(one, other) = SAME_DECK * @ready.closeness(one.name, other.name)

    def kind(one, other)
      asked = one.asks_for?(other) || other.asks_for?(one) ? ASKED_FOR : 0
      return asked unless one.monster? && other.monster?

      asked + (one.card.race == other.card.race ? SAME_RACE : 0) + (one.card.card_attribute == other.card.card_attribute ? SAME_ATTRIBUTE : 0)
    end

    def summon(target, helper)
      return FUSION_SPELL if target.needs_fusion_spell? && helper.fusion_spell?
      return 0 if helper.extra? || !helper.monster?

      level = helper.card.level.to_i
      return MATERIAL if target.type?("Xyz") && level == target.card.level
      return MATERIAL if target.type?("Synchro") && helper.type?("Tuner") && level < target.card.level.to_i
      return OTHER_SCALE if target.card.scale && helper.card.scale && (target.card.scale > 4) != (helper.card.scale > 4)

      0
    end
  end
end
