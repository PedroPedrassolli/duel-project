require "yaml"

module GameData
  module Pool
    FROM_YUGIPEDIA = %w[yugipedia tela epoca].freeze
    NEW_IMAGES = 1_000_000_000

    module_function

    def exceptions(seeds)
      YAML.safe_load_file(File.join(seeds, "cobertura.yml"))["excecoes"].to_h { |item| [ key(item), item ] }
    end

    def key(card) = card.values_at("nome", "passcode", "numero_interno")

    def engine_code(card, exceptions)
      exception = exceptions[key(card)]
      return card["passcode"] unless exception

      exception["codigo"] unless exception["motivo"] == "tirar_do_pool"
    end

    def codes(seeds) = each_code(seeds) { |card, exceptions| engine_code(card, exceptions) } + new_cards(seeds).map { |card| card["passcode"] }

    def new_cards(seeds) = rows(seeds, "novas_eras.yml")
    def new_packs(seeds) = rows(seeds, "novos_pacotes.yml")

    def rows(seeds, name)
      file = File.join(seeds, name)
      File.exist?(file) ? YAML.safe_load_file(file) : []
    end

    def image_code(card, exceptions)
      exception = exceptions[key(card)]
      return card["passcode"] unless exception

      case exception["imagem"]
      when Integer then exception["imagem"]
      when *FROM_YUGIPEDIA then exception["codigo"]
      when true then exception["motivo"] == "usar_oficial" ? exception["codigo"] : card["passcode"]
      end
    end

    def image_codes(seeds)
      each_code(seeds) { |card, exceptions| image_code(card, exceptions) unless yugipedia?(card, exceptions) }
    end

    def new_image_code(card) = NEW_IMAGES + card["passcode"]
    def new_image_codes(seeds) = new_cards(seeds).map { |card| new_image_code(card) }

    def yugipedia_cards(seeds)
      each_code(seeds) do |card, exceptions|
        exception = exceptions[key(card)]
        next unless yugipedia?(card, exceptions)

        { code: exception["codigo"], name: card["nome"], source: card["fonte"], kind: exception["imagem"],
          errata: exception["fonte_texto"], text: exception["texto"] }.compact
      end
    end

    def yugipedia?(card, exceptions) = FROM_YUGIPEDIA.include?(exceptions.dig(key(card), "imagem"))

    def each_code(seeds)
      exceptions = exceptions(seeds)
      YAML.safe_load_file(File.join(seeds, "cartas.yml")).filter_map { |card| yield card, exceptions }.uniq
    end
  end
end
