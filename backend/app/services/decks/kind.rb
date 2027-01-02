module Decks
  class Kind
    MOSTLY = 0.7

    def initialize(monsters)
      @xyz = monsters.select { |monster| monster.type?("Xyz") }
      races = monsters.map(&:race)
      race, times = races.tally.max_by(&:last)
      @race = race if @xyz.empty? && times.to_i >= MOSTLY * races.size
    end

    def include?(traits) = traits.monster? && (same_race?(traits) || material?(traits))

    private

    def same_race?(traits) = !@race.nil? && traits.race == @race
    def material?(traits) = !traits.extra? && @xyz.any? { |xyz| xyz.level == traits.level && xyz.parts.accepts?(traits) }
  end
end
