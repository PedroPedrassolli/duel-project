require "test_helper"

class Economy::LevelTest < ActiveSupport::TestCase
  def climbed(level:, dp:, started: 0) = Economy::Level.climbed(User.new(level:, dp_earned: dp, level_started_dp: started))
  def total(level) = (1...level).sum { |each| Economy::Level.cost(each) }

  it "cada nível pede 100 DP a mais que o anterior, contados do começo do nível atual" do
    assert_equal [ 1_100, 1_200, 6_000 ], [ 1, 2, 50 ].map { |level| Economy::Level.cost(level) }
    assert_equal [ [], [ 5 ], [ 5 ], [ 5, 6 ] ], [ 1_499, 1_500, 3_099, 3_100 ].map { |dp| climbed(level: 5, dp:) }
    assert_equal [ [], [ 5 ] ], [ 6_499, 6_500 ].map { |dp| climbed(level: 5, dp:, started: 5_000) }
  end

  it "o nível 50 pede uns 100 duelos e o 99, uns 340, com 1.700 DP por duelo" do
    assert_equal [ 101, 343 ], [ 50, 99 ].map { |level| (total(level) / 1_700.0).round }
  end

  it "subir paga 10% do que o nível pediu, nunca menos que os 100 de antes" do
    assert_equal [ 110, 600, 1_080 ], [ 1, 50, 98 ].map { |level| Economy::Level.prize(level) }
  end

  it "para no nível 99, mesmo com DP para subir mais" do
    assert_equal [ [ 98 ], [] ], [ 98, 99 ].map { |level| climbed(level:, dp: 100_000) }
  end
end
