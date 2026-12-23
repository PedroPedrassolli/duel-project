module Decks
  module Quality
    HELPFUL = { /add .{0,140}? to your hand/im => 3, /draw \d/i => 3, /Special Summon (?:\d|it|that)/i => 1,
                /destroy (?:it|that|all|both|\d|1|up to)/i => 1, /banish (?:it|that|all|\d)/i => 1 }.freeze
    WEAK = { /\A(?:You can )?(?:gain|increase your) .{0,30}(?:LP|Life Points)/i => -2, /(?:\A|\n|\. )(?:This card )?cannot attack\b(?! directly| the turn)/i => -6 }.freeze
    WITHOUT_TRIBUTE = /You can (?:Special Summon this card \(?from your hand|Normal Summon this card without Tribut)/i
    BY_TRIBUTING = /from your hand\)? by Tribut/i
    USELESS_EQUIP = 1
    TWO_TRIBUTES = 7

    module_function

    def of(card)
      return effect(card) + body(card) if card.card_type == "Monster"

      effect(card) - (card.property == "Equip" ? USELESS_EQUIP : 0)
    end

    def effect(card)
      return 0 if card.card_type == "Monster" && card.monster_types.exclude?("Effect")

      HELPFUL.merge(WEAK).sum { |pattern, points| card.text.to_s.match?(pattern) ? points : 0 }.clamp(-6, 5)
    end

    def body(card)
      return (card.attack.to_i - 1000) / 400.0 unless tribute?(card)

      ((card.attack.to_i - 2000) / 800.0).clamp(-2, 1) - (card.level.to_i >= TWO_TRIBUTES ? 3 : 1)
    end

    def tribute?(card) = card.level.to_i > 4 && !(card.text.to_s.match?(WITHOUT_TRIBUTE) && !card.text.match?(BY_TRIBUTING))
  end
end
