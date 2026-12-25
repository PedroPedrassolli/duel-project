module Decks
  class Points
    FOLLOWS = { "Monster" => 4, "Spell" => 1.5, "Trap" => 1.5 }.freeze
    STRANGER = 1.5

    def initialize(theme)
      @theme = theme
    end

    def of(traits)
      follows = @theme.follows(traits)
      return Strength.of(traits) - STRANGER if follows.zero? && !fits_anywhere?(traits)

      Strength.of(traits) + (FOLLOWS.fetch(traits.kind) * follows)
    end

    private

    def fits_anywhere?(traits) = !traits.monster? && Staples.points.key?(traits.name)
  end
end
