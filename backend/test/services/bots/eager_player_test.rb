require "test_helper"

class Bots::EagerPlayerTest < ActiveSupport::TestCase
  let(:eager) { Bots::EagerPlayer.new(Random.new(1), []) }
  let(:passive) { Bots::PassivePlayer.new(Random.new(1), []) }

  def answers(player, type, **prompt) = Array.new(200) { player.choose({ type:, **prompt }) }

  it "quem ensaia quase sempre ativa e diz sim; obrigado, nunca passa" do
    free = answers(eager, :select_chain, chains: [ {}, {} ], forced: false).pluck(:index)

    assert_includes 5..40, free.count(-1)
    assert_equal [ -1, 0, 1 ], free.uniq.sort
    assert_equal [ 0, 1 ], answers(eager, :select_chain, chains: [ {}, {} ], forced: true).pluck(:index).uniq.sort
    assert_equal [ -1 ], answers(eager, :select_chain, chains: [], forced: false).pluck(:index).uniq
    assert_operator answers(eager, :select_effectyn).pluck(:yes).count(true), :>, 170
    assert_operator answers(eager, :select_yesno).pluck(:yes).count(true), :>, 160
  end

  it "o outro lado do ensaio só responde quando é obrigado" do
    assert_equal [ -1 ], answers(passive, :select_chain, chains: [ {} ], forced: false).pluck(:index).uniq
    assert_equal [ 0 ], answers(passive, :select_chain, chains: [ {} ], forced: true).pluck(:index).uniq
    assert_equal [ false ], answers(passive, :select_effectyn).pluck(:yes).uniq
  end
end
