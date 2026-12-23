module Decks
  class ReadyDecks
    FILE = Rails.root.join("db/seeds/jogo/decks_prontos.yml")

    def self.for(user)
      new(Characters::Roster.shown_to(user).map { |character| character.deck.card_names } + official)
    end

    def self.official = @official ||= YAML.safe_load_file(FILE).pluck("cartas").freeze

    def initialize(decks)
      @size = decks.size
      @using = Hash.new { |hash, name| hash[name] = [] }
      decks.each_with_index { |names, index| names.each { |name| @using[name] << index } }
    end

    def share(name) = decks_with(name).size / @size.to_f

    def closeness(name, other)
      mine, theirs = decks_with(name), decks_with(other)
      return 0 if mine.empty? || theirs.empty?

      (mine & theirs).size / Math.sqrt(mine.size * theirs.size)
    end

    private

    def decks_with(name) = @using.fetch(name, [])
  end
end
