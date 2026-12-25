require "test_helper"

class Decks::NeedsTest < ActiveSupport::TestCase
  def chance(...) = Decks::Needs.chance(...).round(2)

  it "a chance de achar em 8 cartas cresce com as cópias e cai com a quantidade pedida" do
    assert_equal [ 0, 0.2, 0.5, 0.86, 1 ], [ 0, 1, 3, 8, 40 ].map { |copies| chance(1, copies) }
    assert_equal [ 0, 0.26, 0.77 ], [ 1, 5, 12 ].map { |copies| chance(2, copies) }
  end

  it "quem busca no deck só precisa de três alvos, e de tantos quanto pede" do
    assert_equal [ 0, 0.33, 1, 1 ], [ 0, 1, 3, 9 ].map { |copies| chance(1, copies, search: true) }
    assert_equal 0, chance(2, 1, search: true)
  end
end
