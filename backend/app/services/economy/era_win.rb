module Economy
  class EraWin
    attr_reader :deck_era

    def self.of(match, player)
      copies = player.deck.values_at("main", "extra").flatten.compact.tally
      eras = Card.where(engine_code: copies.keys).pluck(:engine_code, :era).each_with_object(Hash.new(0)) { |(code, era), sum| sum[era] += copies[code] }
      new(eras:, character: Characters::Roster.find(match.bot&.character), turns: match.turn)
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
