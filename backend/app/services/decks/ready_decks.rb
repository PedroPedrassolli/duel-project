module Decks
  class ReadyDecks
    FILES = { false => "decks_prontos.yml", true => "decks_prontos_vrains.yml" }.freeze

    def self.for(user)
      vrains = VrainsEra.open_to?(user)
      (@of ||= {})[vrains] ||= new(Characters::Roster.shown_to(user).map { |character| character.deck.card_names } + official(vrains))
    end

    def self.official(vrains) = YAML.safe_load_file(Rails.root.join("db/seeds/jogo", FILES.fetch(vrains))).pluck("cartas")

    attr_reader :decks

    def initialize(decks)
      @decks = decks.map(&:to_set)
    end

    def share(name) = @decks.count { |names| names.include?(name) } / @decks.size.to_f
  end
end
