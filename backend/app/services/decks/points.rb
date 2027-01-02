module Decks
  class Points
    NAMED = 2
    CENTRAL = 0.7
    OUTSIDER = 2
    BEST_OUTSIDER = 3
    PENDULUM_FOLLOWS = { "Monster" => 4, "Spell" => 0.5, "Trap" => 0.5 }.freeze
    STRANGER = 1.5
    SEARCHER = 3

    def initialize(theme, pendulum: false)
      @theme = theme
      @pendulum = pendulum
    end

    def of(traits) = strength(traits) + (@pendulum ? in_pendulum(traits, @theme.follows(traits)) : close(traits))

    private

    def close(traits) = near(traits) + (@theme.central?(traits) ? CENTRAL : 0) - distance(traits)
    def distance(traits) = traits.extra? || fits_anywhere?(traits) ? 0 : OUTSIDER * @theme.richness * (1 - @theme.kinship(traits))

    def strength(traits)
      measured = Strength.of(traits, pendulum: @pendulum)
      @pendulum || traits.extra? || traits.support? || @theme.ours?(traits) ? measured : [ measured, BEST_OUTSIDER ].min
    end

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
