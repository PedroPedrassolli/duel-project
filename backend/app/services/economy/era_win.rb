module Economy
  class EraWin
    attr_reader :deck_era

    def self.of(player, user, eras: Card.eras(player.codes))
      new(eras: player.codes.filter_map { |code| eras[code] }.tally, rival: player.match.bot&.character, turns: player.match.turn, user:)
    end

    def initialize(eras:, rival:, turns:, user:)
      @eras = eras
      @character = Characters::Roster.seen_by(user, rival)
      @turns = turns
      @deck_era = Decks::Era.of(eras.keys, user)
    end

    def fits?(rule)
      rule.all? do |name, value|
        case name
        when "contra_era" then @character&.era == value
        when "contra" then @character&.id == value
        when "deck_ate" then Decks::Era.behind(value, @deck_era).zero?
        when "deck_da_era" then @deck_era == value
        when "turnos" then @turns <= value
        when "cartas_de_cada_era" then DmEra.eras(false).all? { |era| @eras.values_at(*DmEra.stored(era, false)).compact.sum >= value }
        end
      end
    end

    def newer_rival? = @character.present? && Decks::Era.behind(@deck_era, @character.era).positive?
  end
end
