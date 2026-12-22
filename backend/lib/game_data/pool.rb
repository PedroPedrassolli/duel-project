require "yaml"
require_relative "pictures"

module GameData
  module Pool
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
      return Pictures::REDONE + exception["codigo"] if exception["imagem"] == "epoca"

      source = image_source(card, exception)
      source && Pictures.code(source)
    end

    def image_source(card, exception)
      return exception["imagem"] if exception["imagem"].is_a?(Integer)
      return unless exception["imagem"]

      exception["motivo"] == "usar_oficial" ? exception["codigo"] : card["passcode"]
    end

    def pictures(seeds)
      prints = YAML.safe_load_file(File.join(seeds, "imagens_da_epoca.yml"))
      each_code(seeds) do |card, exceptions|
        exception = exceptions[key(card)] || { "imagem" => true }
        source = exception["imagem"] == "epoca" ? prints.fetch(card["nome"]) : image_source(card, exception)
        source && [ image_code(card, exceptions), Pictures.url(source) ]
      end
    end

    def new_image_code(card) = Pictures::NEW + card["passcode"]
    def new_pictures(seeds) = new_cards(seeds).map { |card| [ new_image_code(card), Pictures.url(card["passcode"]) ] }

    def each_code(seeds)
      exceptions = exceptions(seeds)
      YAML.safe_load_file(File.join(seeds, "cartas.yml")).filter_map { |card| yield card, exceptions }.uniq
    end
  end
end
