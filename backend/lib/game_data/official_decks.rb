module GameData
  class OfficialDecks
    LINES = /Structure Deck|Starter Deck|Duelist Entry/
    OTHER_GAMES = /Starter Box|EX-R|Speed Duel|Enhancement|Pegasus|Powercode|Cyberse Link|Link Strike|Codebreaker|Starter Deck 201[789]/
    REGIONS = %w[en ja ko na ae].freeze
    ENOUGH = 20
    SAME = 0.7
    HEADER = [ "Decks prontos que a Konami vendeu, só com as cartas do nosso pool (ADR 0028).",
               "A montagem automática lê deles quais cartas costumam jogar juntas.",
               "Gerado por `bin/rails dados:decks_prontos`: não edite à mão.",
               "Dados do yaml-yugi, que organiza os da Yugipedia (CC BY-SA). Veja o README desta pasta." ].freeze

    def initialize(source:, names:)
      @source = source
      @names = names.to_set
    end

    def decks
      @decks ||= by_product.select { |_name, cards| cards.size >= ENOUGH }.sort_by { |name, cards| [ -cards.size, name ] }
                           .each_with_object([]) { |(name, cards), kept| kept << { nome: name, cartas: cards.sort } unless repeated?(cards, kept) }
    end

    def file = (HEADER.map { |line| "# #{line}" } + decks.map { |deck| block(deck) }).join("\n") + "\n"

    def summary = { decks: decks.size, cartas: decks.flat_map { |deck| deck[:cartas] }.uniq.size }

    private

    def block(deck) = "- nome: #{JSON.generate(deck[:nome])}\n  cartas: [#{deck[:cartas].map { |name| JSON.generate(name) }.join(", ")}]"

    def by_product
      @source.each_with_object(Hash.new { |hash, name| hash[name] = Set[] }) do |data, products|
        name = data.dig("name", "en")
        next unless @names.include?(name)

        REGIONS.flat_map { |region| data.dig("sets", region).to_a }.pluck("set_name").grep(LINES).grep_v(OTHER_GAMES).each { |product| products[product] << name }
      end
    end

    def repeated?(cards, kept) = kept.any? { |deck| (cards & deck[:cartas]).size > SAME * cards.size }
  end
end
