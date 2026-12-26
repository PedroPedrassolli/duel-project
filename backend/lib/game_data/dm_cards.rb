require "json"

module GameData
  class DmCards
    LAST_NUMBER = 6_308
    HEADER = [ "Cartas da era DM: as que a Konami numerou até o fim de 2004, antes da primeira do GX (ADR 0030).",
               "As outras cartas antigas são do GX, com as que só existem no jogo ou no anime e não têm número.",
               "Gerado por `bin/rails dados:cartas_do_dm`: não edite à mão.",
               "Dados do yaml-yugi, que organiza os da Yugipedia (CC BY-SA). Veja o README desta pasta." ].freeze

    def initialize(source:, pool:)
      @pool = pool
      @by_passcode = source.to_h { |data| data.values_at("password", "konami_id") }
      @by_name = source.to_h { |data| [ data.dig("name", "en").to_s.downcase, data["konami_id"] ] }
    end

    def names = @names ||= @pool.select { |card| number(card)&.<= LAST_NUMBER }.pluck("nome").sort

    def file = (HEADER.map { |line| "# #{line}" } + names.map { |name| "- #{JSON.generate(name)}" }).join("\n") + "\n"

    def summary = { dm: names.size, gx: @pool.size - names.size, sem_numero: @pool.count { |card| number(card).nil? } }

    private

    def number(card)
      card.values_at("passcode", "passcode_oficial").compact.filter_map { |passcode| @by_passcode[passcode] }.first || @by_name[card["nome"].downcase]
    end
  end
end
