module Decks
  class Points
    FOLLOWS = { "Monster" => 4, "Spell" => 1.5, "Trap" => 1.5 }.freeze
    PENDULUM_FOLLOWS = FOLLOWS.merge("Spell" => 0.5, "Trap" => 0.5).freeze
    STRANGER = 1.5
    SEARCHER = 3

    def initialize(theme, pendulum: false)
      @theme = theme
      @pendulum = pendulum
      @worth = pendulum ? PENDULUM_FOLLOWS : FOLLOWS
    end

    def of(traits)
      follows = @theme.follows(traits)
      strength = Strength.of(traits, pendulum: @pendulum)
      return strength - STRANGER if follows.zero? && !fits_anywhere?(traits)

      strength + (@worth.fetch(traits.kind) * follows) + (@pendulum && follows >= Theme::ALLY && traits.searches.any? ? SEARCHER : 0)
    end

    private

    def fits_anywhere?(traits) = !traits.monster? && Staples.points.key?(traits.name)
  end
end
