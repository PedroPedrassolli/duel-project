require "test_helper"

class Decks::EraTest < ActiveSupport::TestCase
  before do
    { 1 => "gx", 2 => "5ds", 3 => "zexal" }.each do |engine_code, era|
      Card.create!(engine_code:, name: "Carta #{era}", source_revision: 1, era:)
    end
  end

  it "o deck é da época da carta mais nova dele" do
    _(Decks::Era.of_codes([ 1, 1 ])).must_equal "gx"
    _(Decks::Era.of_codes([ 1, 3, 2 ])).must_equal "zexal"
  end

  it "sem nenhuma carta conhecida, conta como o deck mais antigo" do
    _(Decks::Era.of_codes([ 999 ])).must_equal "gx"
    _(Decks::Era.of_codes([])).must_equal "gx"
  end

  it "conta quantas épocas o deck está atrás do rival, e nunca menos que zero" do
    _(Decks::Era.behind("gx", "arcv")).must_equal 3
    _(Decks::Era.behind("5ds", "zexal")).must_equal 1
    _(Decks::Era.behind("arcv", "arcv")).must_equal 0
    _(Decks::Era.behind("arcv", "gx")).must_equal 0
  end
end
