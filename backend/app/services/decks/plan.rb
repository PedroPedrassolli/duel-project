module Decks
  class Plan < Wish
    LIKELY = 0.3
    SURE = 0.66

    def likely? = chance >= LIKELY
    def usual = likely? ? [ chance / SURE, 1 ].min : 0

    private

    def chance_with(more) = Math.sqrt(super)
  end
end
