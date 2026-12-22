require "test_helper"

describe Duel::Portuguese do
  it "acha a frase sem ligar para maiúsculas, espaços e pontuação do fim, e mantém a interrogação" do
    _(Duel::Portuguese.phrase("Draw 1 card.")).must_equal "Comprar 1 carta"
    _(Duel::Portuguese.phrase("draw  1 CARD")).must_equal "Comprar 1 carta"
    _(Duel::Portuguese.phrase("Draw 1 card?")).must_equal "Comprar 1 carta?"
  end

  it "a frase que ninguém traduziu continua como veio" do
    _(Duel::Portuguese.phrase?("A phrase nobody translated")).must_equal false
    _(Duel::Portuguese.phrase("A phrase nobody translated")).must_equal "A phrase nobody translated"
  end

  it "dá o nome e o texto da ficha" do
    _(Duel::Portuguese.token(73915052)["nome"]).must_equal "Ficha de Ovelha"
    _(Duel::Portuguese.token(1)).must_be_nil
  end
end
