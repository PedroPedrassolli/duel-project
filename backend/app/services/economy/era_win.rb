module Economy
  class EraWin
    attr_reader :deck_era

    def self.of(player, eras: Card.eras(player.codes))
      new(eras: player.codes.filter_map { |code| eras[code] }.tally, character: Characters::Roster.find(player.match.bot&.character),
          turns: player.match.turn)
    end

    def initialize(eras:, character:, turns:)
      @eras = eras
      @character = character
      @turns = turns
      @deck_era = Decks::Era.newest(eras.keys) || Card::ERAS.first
    end

    def fits?(rule)
      rule.all? do |name, value|
        case name
        when "contra_era" then @character&.era == value
        when "contra" then @character&.id == value
        when "deck_ate" then Decks::Era.behind(value, @deck_era).zero?
        when "deck_da_era" then @deck_era == value
        when "turnos" then @turns <= value
        when "cartas_de_cada_era" then Card::ERAS.all? { |era| @eras.fetch(era, 0) >= value }
        end
      end
    end

    def newer_rival? = @character.present? && Decks::Era.behind(@deck_era, @character.era).positive?
  end
end
