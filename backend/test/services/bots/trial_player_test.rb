require "test_helper"

class Bots::TrialPlayerTest < ActiveSupport::TestCase
  POT_OF_GREED = 55_144_522
  MIRROR_FORCE = 44_095_762
  UTOPIA = 84_013_237

  let(:random) { Random.new(1) }
  let(:rules) { Bots::Player.new(team: 0, skill: 3, random:, codes: []) }

  def trial(daring) = Bots::TrialPlayer.new(rules:, daring:, random:, codes: [])

  def answers(type, daring: 1, **prompt)
    player = trial(daring)
    Array.new(200) { player.choose({ prompt: { type:, **prompt } }) }
  end

  def idle(**lists)
    { summonable: [], spsummonable: [], repositionable: [], msetable: [], ssetable: [], activatable: [], to_bp: true, to_ep: true }.merge(lists)
  end

  it "ousado, quase sempre ativa e diz sim; obrigado, nunca passa" do
    free = answers(:select_chain, chains: [ {}, {} ], forced: false).pluck(:index)

    assert_includes 20..60, free.count(-1)
    assert_equal [ -1, 0, 1 ], free.uniq.sort
    assert_equal [ 0, 1 ], answers(:select_chain, chains: [ {}, {} ], forced: true).pluck(:index).uniq.sort
    assert_equal [ -1 ], answers(:select_chain, chains: [], forced: false).pluck(:index).uniq
    assert_operator answers(:select_effectyn).pluck(:yes).count(true), :>, 160
    assert_operator answers(:select_yesno).pluck(:yes).count(true), :>, 150
  end

  it "sem ousadia, joga pela regra; na batalha, sempre" do
    rules.stubs(:choose).returns(:pela_regra)

    assert_equal [ :pela_regra ], answers(:select_effectyn, daring: 0).uniq
    assert_equal [ :pela_regra ], answers(:select_battlecmd).uniq
  end

  it "ousado ou não, responde pela regra no meio do próprio ataque (GXP-470)" do
    attack = { type: "attack", attacker: { controller: 0, location: 4, sequence: 0 }, target: nil }
    asked = { prompt: { type: :select_effectyn, code: UTOPIA }, turn: 3, phase: "battle", events: [ attack ] }
    player = trial(1)

    assert_equal [ { yes: false } ], Array.new(50) { player.choose(asked) }.uniq
  end

  it "na fase principal, tenta de tudo e às vezes para, mas não baixa a magia que só usaria no próprio turno" do
    cards = [ { code: POT_OF_GREED }, { code: MIRROR_FORCE } ]
    choices = answers(:select_idlecmd, **idle(ssetable: cards, summonable: cards.first(1), repositionable: cards.first(1)))

    assert_equal [ { command: "sset", index: 1 }, { command: "summon", index: 0 }, { command: "reposition", index: 0 }, { command: "battle" } ].to_set, choices.to_set
    assert_equal [ { command: "end" } ], answers(:select_idlecmd, **idle(to_bp: false)).uniq
    assert_equal [ { command: "summon", index: 0 } ], answers(:select_idlecmd, **idle(summonable: cards.first(1), to_bp: false, to_ep: false)).uniq
  end
end
