module Characters
  class Progress
    def initialize(user)
      @wins = user.character_wins.pluck(:character, :wins).to_h
      @kept = user.character_unlocks.pluck(:character).to_set
    end

    def wins(character) = @wins.fetch(character.id, 0)

    def unlocked?(character)
      previous = Roster.before(character)
      previous.nil? || wins(previous).positive? || wins(character).positive? || @kept.include?(character.id)
    end
  end
end
