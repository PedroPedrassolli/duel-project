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
end
