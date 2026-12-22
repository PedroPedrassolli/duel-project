module Catalog
  module PortugueseTerms
    TERMS = {
      "Draw Phase" => "Fase de Compra", "Standby Phase" => "Fase de Apoio", "Main Phase" => "Fase Principal",
      "Battle Phase" => "Fase de Batalha", "End Phase" => "Fase Final", "Draw Phases" => "Fases de Compra",
      "Standby Phases" => "Fases de Apoio", "o Damage Step" => "a Etapa de Dano", "Damage Step" => "Etapa de Dano",
      "Life Points" => "Pontos de Vida", "Life points" => "Pontos de Vida"
    }.freeze
    ENGLISH = /\b(?:#{TERMS.keys.sort_by { |term| -term.size }.join("|")})\b/

    module_function

    def call(text) = text&.gsub(ENGLISH, TERMS)
  end
end
