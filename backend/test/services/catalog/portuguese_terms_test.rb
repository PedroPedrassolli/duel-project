require "test_helper"

describe Catalog::PortugueseTerms do
  it "troca os nomes de fase e os Pontos de Vida que o texto oficial deixou em inglês" do
    text = "Durante a End Phase e as Standby Phases, pague 500 Life Points. Na sua Main Phase 1, antes da Battle Phase."

    _(Catalog::PortugueseTerms.call(text))
      .must_equal "Durante a Fase Final e as Fases de Apoio, pague 500 Pontos de Vida. Na sua Fase Principal 1, antes da Fase de Batalha."
  end

  it "acerta o artigo da Etapa de Dano e aceita a carta sem texto" do
    _(Catalog::PortugueseTerms.call("Durante o Damage Step.")).must_equal "Durante a Etapa de Dano."
    _(Catalog::PortugueseTerms.call(nil)).must_be_nil
  end

  it "acerta a grafia antiga e o erro de digitação, com a maiúscula de quem escreveu" do
    _(Catalog::PortugueseTerms.call("Activado pelo adversário. Destrúa 1 mostro; Despois, active-o."))
      .must_equal "Ativado pelo oponente. Destrua 1 monstro; Depois, ative-o."
  end

  it "não mexe no nome entre aspas nem no pedaço de outra palavra" do
    text = "Escolha 1 \"Cavaleiro Union do adversário\" e monstros."

    _(Catalog::PortugueseTerms.call(text)).must_equal text
  end

  it "nenhum texto oficial entra no banco com termo em inglês, grafia antiga ou palavra errada" do
    cards = %w[cartas.yml novas_eras.yml].flat_map { |file| YAML.safe_load_file(Rails.root.join("db/seeds/jogo", file)) }
    texts = cards.flat_map { |card| card.values_at("texto_pt", "texto_pendulo_pt") }.compact.map { |text| Catalog::PortugueseTerms.call(text) }
    wrong = /(?<![[:alpha:]])(activ|actual|adversári|jogador|afect|except)[[:alpha:]]*|\b(Phase|Life Points|Damage Step)\b/i

    _(texts.size).must_be :>, 6_500
    _(texts.map { |text| text.gsub(/"[^"]*"/, "") }.grep(wrong)).must_be_empty
  end
end
