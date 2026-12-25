require "test_helper"

class Decks::ScaleTest < ActiveSupport::TestCase
  include PoolCards

  def scale(name)
    add_cards([ name ])
    Decks::Scale.new(Card.find_by!(name:))
  end

  def numbers(name) = scale(name).values.map { |value| [ value.number, value.company ] }

  it "lê o número da escala, e a que só vale com uma carta da família na outra ponta" do
    assert_equal [ [ 5, [] ] ], numbers("Performage Plushfire")
    assert_equal [ [ 1, [ "Performapal" ] ] ], numbers("Performapal Monkeyboard")
    assert_equal [ [ 1, [ "Magician", "Odd-Eyes" ] ] ], numbers("Stargazer Magician")
  end

  it "a que sobe a própria escala serve nas duas pontas" do
    assert_equal [ [ 2, [] ], [ 7, [ "Performapal", "Magician", "Odd-Eyes" ] ] ], numbers("Performapal Parrotrio")
  end

  it "sabe quem a escala deixa invocar" do
    assert_equal [ "Performapal", "Magician", "Odd-Eyes" ], scale("Performapal Skullcrobat Joker").only
    assert_equal [ "WIND" ], scale("Speedroid Dominobutterfly").only
    assert_empty scale("Performage Mirror Conductor").only
  end
end
