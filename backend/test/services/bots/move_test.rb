require "test_helper"

class Bots::MoveTest < ActiveSupport::TestCase
  def card(code, controller: 0, location: 2, sequence: 0) = { code:, controller:, location:, sequence: }

  def pick_of(*cards, min: 1, max: 2) = { type: :select_card, min:, max:, cards: }

  def move(prompt, choice) = Bots::Move.new(prompt, choice, 0)

  it "acha a mesma carta na pergunta de outro ensaio, mesmo em outra posição da lista" do
    before = { type: "select_idlecmd", summonable: [ card(1), card(2) ] }
    summon = move(before, { command: "summon", index: 1 })

    assert_equal({ command: "summon", index: 0 }, summon.in({ type: :select_idlecmd, summonable: [ card(2, sequence: 4), card(3) ] }))
    assert_nil summon.in({ type: :select_idlecmd, summonable: [ card(3) ] })
    assert_nil summon.in({ type: :select_battlecmd, attackable: [ card(2) ] })
  end

  it "a jogada sem carta vale em qualquer mesa" do
    battle = move({ type: :select_idlecmd, summonable: [] }, { command: "battle" })
    pass = move({ type: :select_chain, chains: [ card(1) ] }, { index: -1 })

    assert_equal [ { command: "battle" }, { index: -1 } ], [ battle.in({ type: :select_idlecmd }), pass.in({ type: :select_chain, chains: [ card(5) ] }) ]
  end

  it "duas cópias da mesma carta são duas escolhas" do
    pick = move(pick_of(card(1), card(2), card(1)), { indexes: [ 0, 2 ] })

    assert_equal({ indexes: [ 1, 2 ] }, pick.in(pick_of(card(2), card(1), card(1))))
    assert_nil pick.in(pick_of(card(1), card(2)))
  end

  it "a escolha ensaiada só vale se a pergunta de agora aceita essa quantidade de cartas" do
    both = move(pick_of(card(1), card(2)), { indexes: [ 0, 1 ] })

    assert_nil both.in(pick_of(card(1), card(2), max: 1))
    assert_nil both.in(pick_of(card(1), card(2), card(3), min: 3, max: 3))
    assert_equal({ indexes: [ 1, 0 ] }, both.in(pick_of(card(2), card(1), min: 2)))
  end

  it "a carta do outro é reconhecida pelo lugar, nunca pelo código" do
    target = move(pick_of(card(7, controller: 1, location: 4, sequence: 2)), { indexes: [ 0 ] })

    assert_equal({ indexes: [ 0 ] }, target.in(pick_of(card(0, controller: 1, location: 4, sequence: 2))))
    assert_nil target.in(pick_of(card(7, controller: 1, location: 4, sequence: 3)))
  end

  it "vale para material, opção e para a resposta que não aponta carta" do
    material = move({ type: :select_unselect_card, selectable: [ card(1) ], unselectable: [ card(2) ] }, { index: 1 })
    option = move({ type: :select_option, options: [ 30, 40 ] }, { index: 1 })
    yes = move({ type: :select_yesno }, { yes: true })

    assert_equal({ index: 0 }, material.in({ type: :select_unselect_card, selectable: [ card(2) ], unselectable: [] }))
    assert_equal({ index: 0 }, option.in({ type: :select_option, options: [ 40 ] }))
    assert_equal({ yes: true }, yes.in({ type: :select_yesno }))
  end
end
