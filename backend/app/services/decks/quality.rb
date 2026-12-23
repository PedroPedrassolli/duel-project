module Decks
  module Quality
    HELPFUL = { /draw \d/i => 3, /Special Summon (?:\d|it|that)/i => 1, /destroy (?:it|that|all|both|\d|1|up to)/i => 1, /banish (?:it|that|all|\d)/i => 1 }.freeze
    SEARCH = /add .{0,140}? to your hand/im
    SEARCHER = { "Monster" => 3, "Spell" => 1, "Trap" => 1 }.freeze
    WEAK = { /\A(?:You can )?(?:gain|increase your) .{0,30}(?:LP|Life Points)/i => -2, /destroy this card|return this card to the hand/i => -3,
             /(?:\A|\n|\. )(?:This card )?cannot attack\b(?! directly| the turn)/i => -6 }.freeze
    EASY = [ /(?:\A|[.\n] ?)You can Special Summon this card \(?from your hand\)?\./i, /without Tribut/i,
             /(?:your opponent controls|you control no|If you control)[^.]{0,140}you can Special Summon this card/i ].freeze
    OUTSIDE = { "Spell" => -2, "Trap" => -1 }.freeze
    WORST = -6
    BEST = 5
    TWO_TRIBUTES = 7

    module_function

    def of(card) = effect(card) + (card.card_type == "Monster" ? body(card) : OUTSIDE.fetch(card.card_type))

    def effect(card)
      return 0 if card.card_type == "Monster" && card.monster_types.exclude?("Effect")

      points = HELPFUL.merge(WEAK).sum { |pattern, value| card.text.to_s.match?(pattern) ? value : 0 }
      (points + (card.text.to_s.match?(SEARCH) ? SEARCHER.fetch(card.card_type) : 0)).clamp(WORST, BEST)
    end

    def body(card)
      return (card.attack.to_i - 1000) / 400.0 unless tribute?(card)

      ((card.attack.to_i - 2000) / 800.0).clamp(-2, 1) - (card.level >= TWO_TRIBUTES ? 3 : 1)
    end

    def tribute?(card)
      card.card_type == "Monster" && !card.monster_types.intersect?(Validator::EXTRA_DECK_TYPES) && card.level.to_i > 4 && EASY.none? { |pattern| card.text.to_s.match?(pattern) }
    end
  end
end
