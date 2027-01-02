require "test_helper"

class Duel::AttackBlockerTest < ActiveSupport::TestCase
  PARTNAGA = 69_211_541
  SILVER_CLAW = 47_075_569
  STARGAZER = 94_415_058
  BLUE_EYES = 89_631_139
  GEMINI_ELF = 69_140_098
  MARAUDING_CAPTAIN = 2_460_565
  ZOMBYRA = 88_472_456
  LINK_SPIDER = 98_978_921
  GRAVITY_BIND = 85_742_772
  MZONE = Duel::Query::MONSTERS
  SZONE = Duel::Query::SPELLS
  UP = DuelPuzzle::FACE_UP_ATTACK
  UP_DEFENSE = 0x4

  before { Duel::Engine.any_instance.expects(:record_error).never }

  def battle(attackers, targets: [], spells: [], extra: nil)
    monsters = [ [ 1, attackers ], [ 0, targets ] ].flat_map do |team, cards|
      cards.each_with_index.map { |(code, position), zone| [ team, code, MZONE, zone, position || UP ] }
    end
    monsters << [ 1, extra, MZONE, 5, UP ] if extra
    puzzle = DuelPuzzle.new(monsters + spells.map { |team, code| [ team, code, SZONE, 0, UP ] }, links: extra.present?).start
    puzzle.choose(puzzle.next_prompt, command: "end")
    puzzle.choose(puzzle.next_prompt, command: "battle")
    puzzle
  end

  def view(puzzle, prompt = puzzle.next_prompt, viewer: 1)
    Duel::View.new(puzzle, viewer).to_h(turn: 2, turn_team: 1, phase: 0x08, prompt:, prompt_team: 1)
  end

  def blockers(view) = view[:sides][1][:monsters].compact.pluck(:cannot_attack)

  it "diz que a Performapal Partnaga segura os monstros de Nível 5 ou menor, inclusive os do dono dela (report 22)" do
    table = view(battle([ [ SILVER_CLAW ], [ STARGAZER ], [ PARTNAGA ], [ BLUE_EYES ], [ SILVER_CLAW, UP_DEFENSE ] ], targets: [ [ GEMINI_ELF ] ]))

    assert_equal [ PARTNAGA, PARTNAGA, PARTNAGA, nil, nil ], blockers(table)
    assert_equal [ BLUE_EYES ], table[:prompt][:attackable].pluck(:code)
  end

  it "diz a armadilha do oponente que proíbe o ataque" do
    table = view(battle([ [ GEMINI_ELF ], [ MARAUDING_CAPTAIN ] ], spells: [ [ 0, GRAVITY_BIND ] ]))

    assert_equal [ GRAVITY_BIND, nil ], blockers(table)
  end

  it "diz quem não deixa escolher nenhum alvo, e a própria carta que não ataca diretamente" do
    captains = [ [ MARAUDING_CAPTAIN ], [ MARAUDING_CAPTAIN ] ]

    assert_equal [ MARAUDING_CAPTAIN ], blockers(view(battle([ [ BLUE_EYES ] ], targets: captains)))
    assert_equal [ ZOMBYRA, nil ], blockers(view(battle([ [ ZOMBYRA ], [ BLUE_EYES ] ])))
  end

  it "vale também para o Link na Zona de Monstros Adicional" do
    table = view(battle([ [ BLUE_EYES ] ], targets: [ [ MARAUDING_CAPTAIN ], [ MARAUDING_CAPTAIN ] ], extra: LINK_SPIDER))

    assert_equal [ MARAUDING_CAPTAIN ] * 2, blockers(table)
    assert_equal MARAUDING_CAPTAIN, table[:sides][1][:monsters][5][:cannot_attack]
  end

  it "não culpa carta nenhuma quando o monstro já atacou" do
    puzzle = battle([ [ BLUE_EYES ], [ GEMINI_ELF ] ])
    prompt = puzzle.next_prompt
    puzzle.choose(prompt, command: "attack", index: 0)

    assert_equal [ nil, nil ], blockers(view(puzzle))
  end

  it "só conta a quem está na Fase de Batalha, sobre os próprios monstros" do
    puzzle = battle([ [ GEMINI_ELF ] ], targets: [ [ GEMINI_ELF ] ], spells: [ [ 0, GRAVITY_BIND ] ])
    prompt = puzzle.next_prompt

    assert_nil view(puzzle, prompt)[:sides][0][:monsters].first[:cannot_attack]
    assert_nil view(puzzle, prompt, viewer: 0)[:sides][1][:monsters].first[:cannot_attack]
    assert_nil view(puzzle, { type: :select_idlecmd })[:sides][1][:monsters].first[:cannot_attack]
  end
end
