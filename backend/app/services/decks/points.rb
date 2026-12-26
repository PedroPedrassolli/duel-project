module Decks
  class Points
    NAMED = 2
    CENTRAL = 0.7
    PENDULUM_FOLLOWS = { "Monster" => 4, "Spell" => 0.5, "Trap" => 0.5 }.freeze
    STRANGER = 1.5
    SEARCHER = 3

    def initialize(theme, pendulum: false)
      @theme = theme
      @pendulum = pendulum
    end

    def of(traits) = Strength.of(traits, pendulum: @pendulum) + (@pendulum ? in_pendulum(traits, @theme.follows(traits)) : close(traits))

    private

    def close(traits) = near(traits) + (@theme.central?(traits) ? CENTRAL : 0)

    def near(traits)
      follows = @theme.follows(traits)
      return follows > Theme::LINKED ? NAMED : 0 if @theme.ours?(traits)

      follows >= Theme::ALLY ? NAMED : follows
    end

    def in_pendulum(traits, follows)
      return -STRANGER if follows.zero? && !fits_anywhere?(traits)

      (PENDULUM_FOLLOWS.fetch(traits.kind) * follows) + (follows >= Theme::ALLY && traits.searches.any? ? SEARCHER : 0)
    end

    def fits_anywhere?(traits) = !traits.monster? && Staples.points.key?(traits.name)
  end
end
