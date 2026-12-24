require "test_helper"

class Bots::QuietRivalTest < ActiveSupport::TestCase
  STRANGER = Duel::Engine::STRANGER

  let(:rules) { stub(choose: :pela_regra) }
  let(:rival) { Bots::QuietRival.new(rules:, random: Random.new(1), codes: []) }

  def answer(type, **prompt) = rival.choose({ prompt: { type:, **prompt } })

  def idle(codes = [], **exits)
    lists = { spsummonable: [], repositionable: [], msetable: [], ssetable: [], activatable: [ { code: 5 } ] }
    answer(:select_idlecmd, summonable: codes.map { |code| { code: } }, **lists, **exits)
  end

  it "invoca só a carta desconhecida e vai para a batalha, sem usar o que o computador não poderia ver" do
    assert_equal({ command: "summon", index: 1 }, idle([ 5, STRANGER ], to_bp: true, to_ep: true))
    assert_equal({ command: "battle" }, idle([ 5 ], to_bp: true, to_ep: true))
    assert_equal({ command: "end" }, idle([ 5 ], to_bp: false, to_ep: true))
    assert_includes %w[summon activate], idle([ 5 ], to_bp: false, to_ep: false)[:command]
  end

  it "ataca e escolhe alvo pela regra, e só responde quando é obrigado" do
    assert_equal %i[pela_regra pela_regra], [ answer(:select_battlecmd), answer(:select_card) ]
    assert_equal [ { index: -1 }, { index: 0 } ], ([ false, true ].map { |forced| answer(:select_chain, chains: [ {} ], forced:) })
    assert_equal({ yes: false }, answer(:select_effectyn))
  end
end
