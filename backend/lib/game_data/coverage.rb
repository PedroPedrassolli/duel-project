require "json"
require "net/http"
require "sqlite3"

module GameData
  class Coverage
    NORMAL_MONSTER = 0x10
    REASONS = %w[pre_errata sem_passcode anime usar_oficial tirar_do_pool sem_script].freeze
    OFFICIAL_INSTEAD = { 15_259_703 => "Toon World", 28_563_545 => "Dragon Seeker",
                         55_821_894 => "Amazoness Fighter", 23_995_346 => "Blue-Eyes Ultimate Dragon" }.freeze
    ENGINE = Pathname.new(File.expand_path("../../vendor/engine", __dir__))
    DATABASES = { "cards.cdb" => false, "cards-unofficial.cdb" => true }.freeze
    SCRIPT_FOLDERS = %w[official pre-errata unofficial].freeze
    YGOPRODECK = URI("https://db.ygoprodeck.com/api/v7/cardinfo.php")

    def self.engine_database(engine = ENGINE)
      DATABASES.flat_map do |file, unofficial|
        SQLite3::Database.new(engine.join("BabelCDB", file).to_s, readonly: true)
          .execute("SELECT d.id, d.alias, d.type, t.name FROM datas d JOIN texts t ON t.id = d.id")
          .map { |id, aka, type, name| { id:, alias: aka, type:, name:, unofficial: } }
      end
    end

    def self.engine_scripts(engine = ENGINE)
      SCRIPT_FOLDERS.index_with do |folder|
        engine.glob("CardScripts/#{folder}/c*.lua").to_set { |path| path.basename.to_s[/\d+/].to_i }
      end
    end

    def self.ygoprodeck_images
      body = Net::HTTP.get(YGOPRODECK, "User-Agent" => Yugipedia::USER_AGENT)
      JSON.parse(body)["data"].flat_map { |card| card["card_images"].pluck("id") }.to_set
    end

    def initialize(cards:, database:, scripts:, images:)
      @cards, @scripts, @images = cards, scripts, images
      @by_id = database.index_by { |row| row[:id] }
      @by_name = database.group_by { |row| [ row[:unofficial], row[:name].downcase ] }
      @pre_errata = database.select { |row| row[:alias].positive? && script?("pre-errata", row[:id]) }
                            .to_h { |row| [ row[:alias], row[:id] ] }.except(*OFFICIAL_INSTEAD.keys)
    end

    attr_writer :era_texts

    def entries
      @entries ||= @cards.map do |card|
        if card["passcode"] then official(card)
        elsif card["sem_passcode"] then without_passcode(card)
        else anime(card)
        end
      end
    end

    def pre_errata_names = entries.select { |entry| entry[:motivo] == "pre_errata" }.pluck(:nome)

    def summary
      { cartas: entries.size, oficiais: entries.count { |entry| entry[:passcode] }, normais: count("normal"),
        **REASONS.to_h { |reason| [ reason.to_sym, count(reason) ] },
        pre_errata_sem_texto: pre_errata_names.count { |name| !era_texts[name] },
        sem_dados: entries.count { |entry| entry[:codigo] && !@by_id[entry[:codigo]] },
        sem_imagem: entries.count { |entry| !entry[:imagem] } }
    end

    def file
      exceptions = entries.reject { |entry| %w[oficial normal].include?(entry[:motivo]) }
      [ "# Pool do jogo × engine (scripts e BabelCDB) × imagens do YGOPRODeck (ADR 0006).",
        "# Regra geral: a carta entra pelo próprio passcode, com o script oficial (carta Normal",
        "# não tem script) e a imagem do YGOPRODeck. Aqui ficam só as exceções:",
        "#   pre_errata: usa o script antigo da carta (o jogo é de 2008) e o texto da época",
        "#     (texto e fonte_texto: a versão da página \"Card Errata:\" que valia quando o jogo saiu);",
        "#   sem_passcode: carta oficial impressa sem passcode; usa a carta da engine de mesmo nome;",
        "#   anime: versão do jogo, pelo script não oficial (VG, mesmo nome ou Anime);",
        "#   usar_oficial: carta do anime sem script; usa a carta impressa depois, de mesmo nome;",
        "#   tirar_do_pool: carta do anime sem script nenhum; fica fora até ganhar um script;",
        "#   sem_script: carta oficial sem script na engine.",
        "# imagem: a carta mostra o mesmo texto da descrição. true (a do YGOPRODeck), false (nenhuma),",
        "#   o código da impressão oficial (a mesma carta), \"epoca\" (a impressão em inglês do set",
        "#   do texto da época), \"tela\" (a carta como aparece no jogo de referência; a impressão",
        "#   de mesmo nome tem outro texto) ou \"yugipedia\" (a impressão promocional ou a tela).",
        "#   O workflow das imagens busca e recorta as três últimas na Yugipedia.",
        "# Gerado por `bin/rails dados:cobertura`: não edite à mão.",
        "resumo: #{flow(summary)}", "excecoes:", *exceptions.map { |entry| "  - #{flow(with_era_text(entry))}" } ].join("\n") + "\n"
    end

    private

    def era_texts = @era_texts || {}

    def with_era_text(entry)
      text = entry[:motivo] == "pre_errata" && era_texts[entry[:nome]]
      text ? entry.merge(texto: text[:texto], fonte_texto: text[:fonte]) : entry
    end

    def official(card)
      code = card["passcode"]
      reason = if @pre_errata[code] then "pre_errata"
      elsif normal?(code) then "normal"
      elsif script?("official", code) || script?("pre-errata", code) then "oficial"
      else "sem_script"
      end
      image = reason == "pre_errata" ? "epoca" : @images.include?(code)
      entry(card, @pre_errata.fetch(code, code), reason, image:)
    end

    def without_passcode(card)
      code = printed_code(card)
      code ? entry(card, code, "sem_passcode", image: @images.include?(code) && code) : anime(card)
    end

    def anime(card)
      name = card["nome"]
      row = [ "#{name} (VG)", name, "#{name} (Anime)" ].lazy.filter_map { |candidate| unofficial(candidate) }.first
      return entry(card, row[:id], "anime", image: anime_image(name), script: row[:name]) if row

      printed = printed_code(card)
      return entry(card, printed, "usar_oficial", image: @images.include?(printed)) if printed

      entry(card, nil, "tirar_do_pool", image: false)
    end

    def anime_image(name)
      printed = @by_name[[ false, name.downcase ]]&.any? { |row| @images.include?(row[:id]) }
      printed ? "tela" : "yugipedia"
    end

    def printed_code(card)
      code = card["passcode_oficial"]
      return code if code && script?("official", code)

      @by_name[[ false, card["nome"].downcase ]]&.find { |row| script?("official", row[:id]) }&.fetch(:id)
    end

    def unofficial(name)
      @by_name[[ true, name.downcase ]]&.find { |row| script?("unofficial", row[:id]) }
    end

    def entry(card, code, reason, image:, script: nil)
      { nome: card["nome"], passcode: card["passcode"], numero_interno: card["numero_interno"],
        codigo: code, motivo: reason, script:, imagem: image }
    end

    def normal?(code) = @by_id.dig(code, :type).to_i & NORMAL_MONSTER != 0
    def script?(folder, id) = @scripts.fetch(folder).include?(id)
    def count(reason) = entries.count { |entry| entry[:motivo] == reason }
    def flow(hash) = "{ #{hash.compact.map { |key, value| "#{key}: #{JSON.generate(value)}" }.join(', ')} }"
  end
end
