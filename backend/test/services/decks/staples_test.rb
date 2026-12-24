require "test_helper"

class Decks::StaplesTest < ActiveSupport::TestCase
  it "toda carta coringa existe no jogo e vale de 1 a 14 pontos" do
    assert_empty Decks::Staples.points.keys - PoolCards.pool.keys
    assert_empty(Decks::Staples.points.reject { |_name, points| points.between?(1, 14) })
  end
end
