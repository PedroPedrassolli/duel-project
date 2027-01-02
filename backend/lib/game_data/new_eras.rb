require "json"

module GameData
  class NewEras
    LAST_NUMBERS = { "gx" => 7_935, "5ds" => 9_574, "zexal" => 11_209, "arcv" => 13_033, "vrains" => 15_144 }.freeze
    PENDULUM = "Pendulum".freeze
    LINK_ERA = %w[Cyberse Link].freeze
    ARROWS = %w[↖ ⬆ ↗ ⬅ ➡ ↙ ⬇ ↘].freeze
    FILES = {
      "novas_eras.yml" => { eras: %w[gx 5ds zexal arcv], task: "novas_eras", about: "até o fim da era Arc-V (ADR 0026)",
                            era: "gx (o que faltava até julho de 2008), 5ds, zexal ou arcv", kinds: [] },
      "vrains.yml" => { eras: %w[vrains], task: "vrains", about: "na era VRAINS, até março de 2020", era: "vrains",
                        kinds: [ "link e setas: só em monstro Link, com uma seta para cada ponto do número de Link." ] }
    }.freeze

    def self.read(directory) = Dir[File.join(directory, "*.json")].map { |path| JSON.parse(File.read(path)) }

    def initialize(source:, pool:, engine_types:)
      @source = source
      @engine_types = engine_types
      @passcodes = pool.flat_map { |card| card.values_at("passcode", "passcode_oficial") }.compact.to_set
      @names = pool.to_set { |card| card["nome"].downcase }
    end

    def self.header(file)
      about = FILES.fetch(file)
      [ "Cartas que entram depois do jogo de referência, #{about[:about]}.", "era: #{about[:era]}.",
        "nivel: o nível ou, num monstro Xyz, a classe.", *about[:kinds],
        "escala, texto_pendulo e texto_pendulo_pt: só em monstro Pêndulo.",
        "pagina: a página da carta (yugipedia.com/index.php?curid=N).",
        "Gerado por `bin/rails dados:#{about[:task]}`: não edite à mão.",
        "Dados do yaml-yugi, que organiza os da Yugipedia (CC BY-SA). Veja o README desta pasta." ]
    end

    def cards
      @cards ||= @source.filter_map { |data| card(data) if wanted?(data) }.sort_by { |card| [ LAST_NUMBERS.keys.index(card[:era]), card[:nome] ] }
    end

    def file(name)
      rows = cards.select { |card| FILES.dig(name, :eras).include?(card[:era]) }
      (self.class.header(name).map { |line| "# #{line}" } + rows.map { |card| block(card) }).join("\n") + "\n"
    end

    def summary = { cartas: cards.size, **cards.pluck(:era).tally.transform_keys(&:to_sym), sem_texto_pt: cards.count { |card| !card[:texto_pt] } }

    def era(data)
      number = data["konami_id"]
      return unless number&.<=(LAST_NUMBERS["vrains"])
      return "vrains" if types(data).intersect?(LINK_ERA)
      return "arcv" if types(data).include?(PENDULUM) && number <= LAST_NUMBERS["arcv"]

      LAST_NUMBERS.find { |_era, last| number <= last }&.first
    end

    def card(data)
      pendulum = data["pendulum_effect"] || {}
      { nome: data.dig("name", "en"), era: era(data), passcode: data["password"], tipo: data["card_type"],
        propriedade: data["property"], atributo: data["attribute"], raca: types(data).first, tipos: kinds(data),
        nivel: data["level"] || data["rank"], link: arrows(data)&.size, setas: arrows(data), escala: data["pendulum_scale"], atk: number(data["atk"]), def: number(data["def"]),
        texto: data.dig("text", "en"), texto_pendulo: pendulum["en"], nome_pt: data.dig("name", "pt"),
        texto_pt: data.dig("text", "pt"), texto_pendulo_pt: pendulum["pt"], pagina: data["yugipedia_page_id"] }.compact
    end

    private

    def wanted?(data) = era(data) && @engine_types.key?(data["password"]) && !in_pool?(data)

    def in_pool?(data) = @passcodes.include?(data["password"]) || @names.include?(data.dig("name", "en").downcase)

    def kinds(data) = (Duel::CardSummary.monster_types(@engine_types.fetch(data["password"])) if data["card_type"] == "Monster")

    def arrows(data) = data["link_arrows"]&.sort_by { |arrow| ARROWS.index(arrow) }

    def types(data) = data["monster_type_line"].to_s.split("/").map(&:strip)

    def number(value) = (value if value.is_a?(Integer))

    def block(card)
      card.map.with_index { |(key, value), index| "#{index.zero? ? '-' : ' '} #{key}: #{JSON.generate(value)}" }.join("\n")
    end
  end
end
