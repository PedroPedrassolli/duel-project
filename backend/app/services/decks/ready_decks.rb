module Decks
  class ReadyDecks
    FILE = Rails.root.join("db/seeds/jogo/decks_prontos.yml")

    def self.for(user)
      roster = Characters::Roster.shown_to(user)
      (@of ||= {})[roster.size] ||= new(roster.map { |character| character.deck.card_names } + official)
    end

    def self.official = @official ||= YAML.safe_load_file(FILE).pluck("cartas").freeze

    attr_reader :decks

    def initialize(decks)
      @decks = decks
    end

    def share(name) = @decks.count { |names| names.include?(name) } / @decks.size.to_f
  end
end
