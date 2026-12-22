module Catalog
  class Importer
    RARITIES = { "comum" => "common", "rara" => "rare", "super_rara" => "super_rare",
                 "ultra_rara" => "ultra_rare" }.freeze
    STATUSES = { "proibida" => "forbidden", "limitada" => "limited",
                 "semi_limitada" => "semi_limited" }.freeze
    COPIES = { "proibida" => 0, "limitada" => 1, "semi_limitada" => 2 }.freeze
    MIX = 4
    DEFAULT_BANLIST = "Padrão do jogo".freeze

    def initialize(directory = Rails.root.join("db/seeds/jogo"))
      @directory = Pathname(directory)
    end

    def run
      ApplicationRecord.transaction do
        [ PackCard, BanlistEntry, ConverterGroupCard ].each(&:delete_all)
        import_cards
        import_packs
        import_banlist
        import_converter
      end
      { cards: Card.count, packs: Pack.count, pack_cards: PackCard.count,
        banlist_entries: BanlistEntry.count, converter_cards: ConverterGroupCard.count }
    end

    private

    def load(name) = YAML.safe_load_file(@directory.join(name))

    def import_cards
      rows = (cards.filter_map { |card| card_row(card) } + new_cards.map { |card| new_card_row(card) }).uniq { |row| row[:engine_code] }
      Card.upsert_all(rows, unique_by: :engine_code, record_timestamps: true)
      Card.where.not(engine_code: rows.pluck(:engine_code)).destroy_all
      @card_ids = Card.pluck(:engine_code, :id).to_h
    end

    def cards = @cards ||= load("cartas.yml")
    def new_cards = @new_cards ||= GameData::Pool.new_cards(@directory)

    def card_row(card)
      code = engine_code(card)
      code && { engine_code: code, passcode: card["passcode"], internal_number: card["numero_interno"],
                image_code: GameData::Pool.image_code(card, exceptions),
                name: card["nome"], name_in_game: card["nome_no_jogo"], era: "gx", upcoming: false, **shown(card) }
    end

    def new_card_row(card)
      { engine_code: card["passcode"], passcode: card["passcode"], internal_number: nil, image_code: GameData::Pool.new_image_code(card),
        name: card["nome"], name_in_game: nil, era: card["era"], upcoming: true, **printed(card["nome"], card, card["texto"]) }
    end

    def shown(card)
      exception = exceptions[GameData::Pool.key(card)]
      data = exception&.dig("motivo") == "usar_oficial" && card["impressao"] || card
      printed(card["nome"], data, exception&.dig("texto") || data["texto"])
    end

    def printed(name, data, text)
      { name_pt: data["nome_pt"] || portuguese_names[name], card_type: data["tipo"], property: data["propriedade"],
        card_attribute: data["atributo"], race: data["raca"], monster_types: data["tipos"] || [],
        level: data["nivel"], scale: data["escala"], attack: data["atk"], defense: data["def"], text:,
        pendulum_text: data["texto_pendulo"], pendulum_text_pt: PortugueseTerms.call(data["texto_pendulo_pt"]),
        **portuguese(name, data, text), source_revision: data["fonte"], source_page: data["pagina"] }
    end

    def portuguese(name, data, text)
      ours = translations[name]
      ours = nil unless ours&.dig("texto") == text
      official = data["texto_pt"] if text == data["texto"]
      return { text_pt: PortugueseTerms.call(official), text_pt_unofficial: false } if official && !ours&.dig("substitui")

      { text_pt: ours&.dig("texto_pt"), text_pt_unofficial: ours.present? }
    end

    def portuguese_names = @portuguese_names ||= load("nomes_em_portugues.yml").values.reduce(:merge)

    def translations = @translations ||= load("traducoes.yml").index_by { |item| item["nome"] }

    def engine_code(card) = GameData::Pool.engine_code(card, exceptions)

    def exceptions = @exceptions ||= GameData::Pool.exceptions(@directory)

    def card_id(reference)
      card = cards_by_passcode[reference["passcode"]] || cards_by_internal[reference["numero_interno"]] ||
             cards_by_name[reference["nome"]]
      code = card && engine_code(card)
      code && @card_ids[code]
    end

    def cards_by_passcode = @cards_by_passcode ||= index_cards("passcode")
    def cards_by_internal = @cards_by_internal ||= index_cards("numero_interno")
    def index_cards(field) = cards.select { |card| card[field] }.index_by { |card| card[field] }
    def cards_by_name = @cards_by_name ||= cards.index_by { |card| card["nome"] }

    def import_packs
      availability = load("disponibilidade.yml")
      rows = packs.map { |pack| pack_row(pack, availability.fetch(pack["nome"])) } +
             new_packs.map { |pack| pack_row(pack, pack["regra"]).merge(era: pack["era"], upcoming: true) }
      Pack.upsert_all(rows, unique_by: :name, record_timestamps: true)
      Pack.where.not(name: rows.pluck(:name)).destroy_all
      pack_ids = Pack.pluck(:name, :id).to_h
      insert(PackCard, packs.flat_map { |pack| pack_card_rows(pack, pack_ids.fetch(pack["nome"])) } +
                       new_packs.flat_map { |pack| new_pack_card_rows(pack, pack_ids.fetch(pack["nome"])) })
    end

    def packs = @packs ||= load("pacotes.yml")
    def new_packs = @new_packs ||= GameData::Pool.new_packs(@directory)

    def pack_row(pack, availability)
      { name: pack["nome"], position: pack["ordem"], price: pack["preco"], cards_per_pack: pack["cartas_por_pacote"], availability:,
        source_revision: pack["fonte"], era: "gx", upcoming: false }
    end

    def new_pack_card_rows(pack, pack_id)
      pack["cartas"].map { |item| { pack_id:, card_id: @card_ids.fetch(item["passcode"]), rarity: RARITIES.fetch(item["raridade"]) } }
    end

    def pack_card_rows(pack, pack_id)
      contents(pack).filter_map { |item| [ card_id(item), item["raridade"] ] }
                    .select(&:first).uniq(&:first)
                    .map { |card_id, rarity| { pack_id:, card_id:, rarity: RARITIES.fetch(rarity) } }
    end

    def contents(pack)
      rule = pack["inclui"]
      return pack["cartas"] unless rule

      sources = packs.reject { |other| other["inclui"] }
      if rule["primeiros_pacotes"]
        sources = sources.select { |other| other["ordem"] <= rule["primeiros_pacotes"] && rule["exceto"].exclude?(other["nome"]) }
      end
      sources.flat_map { |other| other["cartas"] } + pack["cartas"]
    end

    def import_banlist
      banlist = load("banlist.yml")
      Banlist.upsert({ name: DEFAULT_BANLIST, source_revision: banlist["fonte"] }, unique_by: :name, record_timestamps: true)
      banlist_id = Banlist.find_by!(name: DEFAULT_BANLIST).id
      used = character_copies
      rows = (banlist["cartas"] + new_banlist).filter_map do |item|
        status = status_for_characters(item["status"], used[item["nome"]])
        id = status && (card_id(item) || new_card_ids[item["nome"]])
        id && { banlist_id:, card_id: id, status: STATUSES.fetch(status) }
      end
      insert(BanlistEntry, rows.uniq { |row| row[:card_id] })
    end

    def new_banlist
      file = @directory.join("banlist_novas_eras.yml")
      file.exist? ? YAML.safe_load_file(file)["cartas"] : []
    end

    def new_card_ids = @new_card_ids ||= new_cards.to_h { |card| [ card["nome"], @card_ids.fetch(card["passcode"]) ] }

    def character_copies
      files = @directory.glob("{,novos_}personagens.yml")
      copies = Hash.new(0)

      files.flat_map { |file| YAML.safe_load_file(file)["personagens"] }.each do |character|
        deck = character["deck"]
        counts = (deck["principal"].to_a + deck["extra"].to_a).each_with_object(Hash.new(0)) { |row, total| total[row["nome"]] += row["quantidade"] }
        counts.each { |name, count| copies[name] = [ copies[name], count ].max }
      end
      copies
    end

    def status_for_characters(status, copies) = copies > COPIES.fetch(status) ? COPIES.key(copies) : status

    def import_converter
      groups = load("conversor.yml")["grupos"]
      ConverterGroup.upsert_all(groups.keys.map { |amount| { amount: } }, unique_by: :amount, record_timestamps: true)
      ConverterGroup.where.not(amount: groups.keys).destroy_all
      group_ids = ConverterGroup.pluck(:amount, :id).to_h
      rows = groups.flat_map do |amount, names|
        names.filter_map { |name| card_id("nome" => name) }.uniq.map { |id| { converter_group_id: group_ids.fetch(amount), card_id: id } }
      end
      insert(ConverterGroupCard, rows + new_converter_rows(group_ids))
    end

    def new_converter_rows(group_ids)
      amounts = group_ids.keys.sort
      eras = new_cards.to_h { |card| card.values_at("passcode", "era") }
      new_packs.flat_map { |pack| pack["cartas"] }.group_by { |item| eras.fetch(item["passcode"]) }.values.flat_map do |items|
        items.sort_by { |item| converter_rank(item) }.each_with_index.map do |item, index|
          { converter_group_id: group_ids.fetch(amounts[index * amounts.size / items.size]), card_id: @card_ids.fetch(item["passcode"]) }
        end
      end
    end

    def converter_rank(item) = RARITIES.keys.index(item["raridade"]) + (MIX * (item["passcode"] % 997) / 997.0)

    def insert(model, rows)
      model.insert_all!(rows, record_timestamps: true) if rows.any?
    end
  end
end
