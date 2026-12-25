module Decks
  module Needs
    SEEN = 8
    DECK = AutoBuild::SIZE
    SEARCHED = 3.0
    MOST = 5

    module_function

    def exactly(copies, drawn) = choose(copies, drawn) * choose(DECK - copies, SEEN - drawn) / choose(DECK, SEEN).to_f
    def choose(all, some) = some > all ? 0 : (0...some).reduce(1) { |ways, step| ways * (all - step) / (step + 1) }

    CHANCES = (0..MOST).map { |amount| (0..DECK).map { |copies| 1 - (0...amount).sum { |drawn| exactly(copies, drawn) } } }.freeze

    def chance(amount, copies, search: false)
      return [ copies / SEARCHED, 1 ].min if search && copies >= amount

      CHANCES[amount.clamp(0, MOST)][copies.clamp(0, DECK)]
    end
  end
end
