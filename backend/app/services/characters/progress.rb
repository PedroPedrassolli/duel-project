module Characters
  class Progress
    def initialize(user)
      @user = user
      @wins = user.character_wins.order(:updated_at).pluck(:character, :wins).to_h
      @kept = user.character_unlocks.pluck(:character).to_set
    end

    def wins(character) = @wins.fetch(character.id, 0)

    def unlocked?(character)
      previous = Roster.before(character)
      previous.nil? || wins(previous).positive? || wins(character).positive? || @kept.include?(character.id)
    end

    def suggested
      open = Roster.shown_to(@user).select { |character| wins(character).zero? && unlocked?(character) }
      last_era = Roster.find(@wins.keys.last)&.era
      open.find { |character| character.era == last_era } || open.first
    end
  end
end
