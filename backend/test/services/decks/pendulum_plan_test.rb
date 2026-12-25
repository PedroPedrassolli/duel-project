require "test_helper"

class Decks::PendulumPlanTest < ActiveSupport::TestCase
  def traits(name, level: 4, **card) = Decks::Traits.new(Card.new(name:, card_type: "Monster", monster_types: %w[Effect], level:, **card), [])
  def choices(*scales) = Decks::PendulumPlan.new(scales.map { |scale| traits("Escala #{scale}", scale:) }).choices

  it "pede uma escala baixa, uma alta e monstros que caibam entre as duas" do
    low, high, between = choices(1, 8).sole
    small, big = traits("Pequeno", level: 4), traits("Grande", level: 8)

    assert_equal([ true, false ], [ 1, 8 ].map { |scale| low.met_by?(traits("E", scale:)) })
    assert_equal([ false, true ], [ 1, 8 ].map { |scale| high.met_by?(traits("E", scale:)) })
    assert_equal([ true, false ], [ small, big ].map { |monster| between.met_by?(monster) })
    assert_equal 2, between.amount
    refute low.met_by?(small)
  end

  it "sem uma das pontas, ou sem espaço entre elas, não há plano" do
    assert_empty choices(1, 2, 3)
    assert_empty choices(4, 5)
    assert_equal 2, choices(1, 4, 8).size
  end
end
