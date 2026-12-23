module Decks
  module Quality
    HELPFUL = {
      /add (?:up to )?\d.{0,120}? (?:from your Deck )?to your hand/i => 2,
      /draw \d/i => 2,
      /Special Summon \d/i => 2,
      /destroy (?:it|that|all|both|\d|1|up to)/i => 1,
      /negate/i => 1,
      /banish (?:it|that|all|\d)/i => 1
    }.freeze
    WEAK = {
      /\AEquip/i => -2,
      /gain \d+ (?:LP|Life Points)/i => -1,
      /pay|discard 1|Tribute 1/i => -0.5,
      /cannot attack/i => -1
    }.freeze
    EASY = /You can Special Summon this card (?:\(from your hand\)|from your hand)|You can Normal Summon this card without Tribut|Special Summon (?:it|this card) from your hand/i

    module_function

    def of(card)
      text = card.text.to_s
      points = card.card_type == "Monster" && !card.monster_types.include?("Effect") ? 0 : effect(text)
      return points + (points.zero? ? -1 : 0) unless card.card_type == "Monster"

      points + body(card)
    end

    def body(card)
      return (card.attack.to_i - 1000) / 400.0 if easy_to_summon?(card)

      ((card.attack.to_i - 2000) / 800.0).clamp(-2, 1) - (card.level > 6 ? 3 : 1)
    end

    def effect(text) = (HELPFUL.sum { |pattern, value| text.match?(pattern) ? value : 0 } + WEAK.sum { |pattern, value| text.match?(pattern) ? value : 0 }).clamp(-3, 4)

    def easy_to_summon?(card) = card.level.to_i < 5 || card.text.to_s.match?(EASY)
  end
end
