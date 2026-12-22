require "test_helper"

describe Pack do
  it "mostra o nome em português; o das épocas novas já nasce em português" do
    _(Pack.new(name: "Raging Waters").title).must_equal "Águas Furiosas"
    _(Pack.title("Mar Fundo")).must_equal "Mar Fundo"
  end

  it "todo pacote do jogo de referência tem nome em português, sem repetir nome" do
    files = %w[pacotes.yml novos_pacotes.yml].map { |file| YAML.safe_load_file(Rails.root.join("db/seeds/jogo", file)).pluck("nome") }
    titles = files.flatten.map { |name| Pack.title(name) }

    _(Pack::PORTUGUESE.keys.sort).must_equal files.first.sort
    _(titles.uniq).must_equal titles
  end
end
