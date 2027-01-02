require "test_helper"

class Duel::BattleShieldsTest < ActiveSupport::TestCase
  DARK_MAGICIAN = 46_986_414
  BLUE_EYES = 89_631_139
  VISER_DES = 56_043_446
  MARSHMALLON = 31_305_911
  GOGOGO_GOLEM = 62_476_815
  BUBBLE_BARRIER = 79_777_187
  PERFORMAPAL_CORN = 33_103_459
  MORNING_STAR = 72_006_609
  ABROLHOS = 31_053_337
  MZONE = Duel::Query::MONSTERS
  UP = DuelPuzzle::FACE_UP_ATTACK
  DOWN = DuelPuzzle::FACE_DOWN_DEFENSE
  UP_DEFENSE = 0x4
  ATTACK_TARGET = 549

  before { Duel::Engine.any_instance.expects(:record_error).never }

  def battle(attackers, targets, spells: [])
    monsters = [ [ 1, attackers ], [ 0, targets ] ].flat_map do |team, cards|
      cards.each_with_index.map { |(code, position), zone| [ team, code, MZONE, zone, position ] }
    end
    puzzle = DuelPuzzle.new(monsters + spells.map { |code| [ 0, code, Duel::Query::SPELLS, 0, UP ] }).start
    puzzle.choose(puzzle.next_prompt, command: "end")
    puzzle.choose(puzzle.next_prompt, command: "battle")
    puzzle
  end

  def attack(puzzle, attacker)
    prompt = puzzle.next_prompt
    index = prompt[:attackable].index { |card| card[:code] == attacker }
    puzzle.choose(prompt, command: "attack", index:)
    target = puzzle.next_prompt
    target.merge(hint: Duel::MessageParser.select_hint(puzzle.messages, target))
  end

  def shields(puzzle, prompt, viewer: 1)
    view = Duel::View.new(puzzle, viewer).to_h(turn: 2, turn_team: 1, phase: 0x08, prompt:, prompt_team: 1)
    view[:prompt][:cards].map { |card| card.slice(:target_survives, :attacker_survives) }
  end

  def battle_events(puzzle)
    puzzle.next_prompt
    Duel::Events.from(puzzle.messages).select { |event| event[:type] == "battle" }
  end

  it "a escolha do alvo diz qual monstro não cai em batalha, e o virado para baixo não entrega nada" do
    puzzle = battle([ [ BLUE_EYES, UP ] ], [ [ MARSHMALLON, UP ], [ DARK_MAGICIAN, UP ], [ MARSHMALLON, DOWN ] ])
    prompt = attack(puzzle, BLUE_EYES)

    assert_equal ATTACK_TARGET, prompt[:hint]
    assert_equal [ { target_survives: true }, {}, {} ], shields(puzzle, prompt)
  end

  it "o atacante protegido também aparece, e a carta que protegeu entra no resumo do combate" do
    puzzle = battle([ [ MARSHMALLON, UP ] ], [ [ DARK_MAGICIAN, UP ] ])
    prompt = attack(puzzle, MARSHMALLON)

    assert_equal [ { attacker_survives: true } ], shields(puzzle, prompt)
    puzzle.choose(prompt, indexes: [ 0 ])
    assert_equal [ { type: "battle", codes: [ MARSHMALLON ] } ], battle_events(puzzle)
  end

  it "a proteção de uma vez por turno vale no primeiro ataque e acaba no segundo" do
    puzzle = battle([ [ BLUE_EYES, UP ], [ DARK_MAGICIAN, UP ] ], [ [ GOGOGO_GOLEM, UP_DEFENSE ] ])
    first = attack(puzzle, BLUE_EYES)
    assert_equal [ { target_survives: true } ], shields(puzzle, first)
    puzzle.choose(first, indexes: [ 0 ])

    second = attack(puzzle, DARK_MAGICIAN)
    assert_equal [ {} ], shields(puzzle, second)
  end

  it "a proteção que uma carta contínua dá uma vez por turno também conta" do
    puzzle = battle([ [ BLUE_EYES, UP ], [ DARK_MAGICIAN, UP ] ], [ [ PERFORMAPAL_CORN, UP ] ], spells: [ BUBBLE_BARRIER ])
    first = attack(puzzle, BLUE_EYES)
    assert_equal [ { target_survives: true } ], shields(puzzle, first)
    puzzle.choose(first, indexes: [ 0 ])

    second = attack(puzzle, DARK_MAGICIAN)
    assert_equal [ {} ], shields(puzzle, second)
  end

  it "a proteção que depende do alvo já vale na hora de escolher, e a Morning Star olha a coluna de quem ataca" do
    puzzle = battle([ [ BLUE_EYES, UP ] ], [ [ DARK_MAGICIAN, UP ], [ MORNING_STAR, UP ], [ DARK_MAGICIAN, UP ], [ ABROLHOS, UP ], [ MORNING_STAR, UP ] ])
    assert_equal [ {}, { target_survives: true }, {}, { attacker_survives: true }, {} ], shields(puzzle, attack(puzzle, BLUE_EYES))
  end

  it "sem ataque em andamento, ninguém está protegido" do
    puzzle = DuelPuzzle.new([ [ 0, MARSHMALLON, MZONE, 0, UP ] ]).start
    puzzle.next_prompt

    assert_empty puzzle.battle_shields(0, 0)
  end

  it "o empate que não destrói ninguém vira um aviso sem carta, e a batalha com destruição não vira aviso" do
    tie = battle([ [ DARK_MAGICIAN, UP ] ], [ [ BLUE_EYES, UP_DEFENSE ] ])
    tie.choose(attack(tie, DARK_MAGICIAN), indexes: [ 0 ])
    assert_equal [ { type: "battle", codes: [] } ], battle_events(tie)

    win = battle([ [ BLUE_EYES, UP ] ], [ [ DARK_MAGICIAN, UP ] ])
    win.choose(attack(win, BLUE_EYES), indexes: [ 0 ])
    assert_empty battle_events(win)
  end
end
