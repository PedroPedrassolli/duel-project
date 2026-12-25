module Decks
  class FamilyPlan
    WORTH = 40
    TOGETHER = 2

    def initialize(code)
      @code = code
      @copies = 0
    end

    def worth = WORTH

    def add(traits, copies)
      @copies += copies if family?(traits)
    end

    def chance(more = 0) = Needs.chance(TOGETHER, @copies + more)
    def gain(traits) = family?(traits) ? chance(1) - chance : 0

    private

    def family?(traits) = traits.codes.include?(@code)
  end
end
