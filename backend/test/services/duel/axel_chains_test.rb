require "test_helper"

class Duel::AxelChainsTest < ActiveSupport::TestCase
  MORPHING_JAR = 33_508_719
  SOLAR_FLARE_DRAGON = 45_985_838
  VOLCANIC_BLASTER = 81_020_140
  VOLCANIC_COUNTER = 66_436_257
  VOLCANIC_HAMMERER = 54_514_594
  VOLCANIC_ROCKET = 76_459_806
  VOLCANIC_SCATTERSHOT = 69_750_546
  VOLCANIC_SHELL = 33_365_932
  VOLCANIC_SLICER = 17_415_895
  BIG_BANG_SHOT = 61_127_349
  BLAZE_ACCELERATOR = 69_537_999
  HEAVY_STORM = 19_613_556
  MONSTER_REBORN = 83_764_718
  MYSTICAL_SPACE_TYPHOON = 5_318_639
  POT_OF_AVARICE = 67_169_062
  PREMATURE_BURIAL = 70_828_912
  SWORDS = 72_302_403
  WILD_FIRE = 68_815_401
  BACKFIRE = 82_705_573
  DIMENSION_WALL = 67_095_270
  MIRROR_FORCE = 44_095_762
  TORRENTIAL_TRIBUTE = 53_582_587
  WIDESPREAD_RUIN = 77_754_944
  DARK_MAGICIAN = 46_986_414
  BLUE_EYES = 89_631_139

  HAND = Duel::Query::HAND
  MZONE = Duel::Query::MONSTERS
  SZONE = Duel::Query::SPELLS
  GRAVE = Duel::Query::GRAVE
  DECK = Duel::Query::DECK
  UP = DuelPuzzle::FACE_UP_ATTACK
  DOWN = DuelPuzzle::FACE_DOWN_DEFENSE
  SET = 0xa

  before { Duel::Engine.any_instance.expects(:record_error).never }

  def start(cards, **options) = GamePuzzle.new(cards, **options).start

  def drive(puzzle, prompt, want: [], pick: nil)
    want = want.dup
    loop do
      case prompt&.dig(:type)
      when :select_chain
        index = prompt[:chains].index { |card| want.include?(card[:code]) }
        want.delete_at(want.index(prompt[:chains][index][:code])) if index
        index ||= 0 if prompt[:forced]
        puzzle.choose(prompt, index: index || -1)
      when :select_effectyn, :select_yesno
        yes = want.include?(prompt[:code])
        want.delete_at(want.index(prompt[:code])) if yes
        puzzle.choose(prompt, yes:)
      when :select_card, :select_tribute then puzzle.choose(prompt, indexes: pick ? pick.call(prompt) : (0...prompt[:min]).to_a)
      when :select_option then puzzle.choose(prompt, index: 0)
      when :select_position then puzzle.choose(prompt, position: UP)
      else return prompt
      end
      prompt = puzzle.next_prompt
    end
  end

  def activate(puzzle, idle, code, **options)
    index = idle[:activatable].index { |card| card[:code] == code }
    assert index, "a carta #{code} devia poder ser ativada"
    puzzle.choose(idle, command: "activate", index:)
    drive(puzzle, puzzle.next_prompt, **options)
  end

  def attack(puzzle, idle, attacker, **options)
    puzzle.choose(idle, command: "battle")
    battle = puzzle.next_prompt
    index = battle[:attackable].index { |card| card[:code] == attacker }
    puzzle.choose(battle, command: "attack", index:)
    drive(puzzle, puzzle.next_prompt, **options)
  end

  def opponent_turn(puzzle)
    puzzle.choose(puzzle.next_prompt, command: "end")
    puzzle.next_prompt
  end

  def codes(puzzle, team, location) = puzzle.query_location(team, location).compact.pluck(:code)

  def assert_only(puzzle, cards)
    assert_equal cards.sort, puzzle.activated.sort, "só as cartas escolhidas entram na corrente"
    assert_equal cards.sort, puzzle.resolved.sort, "todas as cartas da corrente resolvem"
    assert_empty puzzle.negated
  end

  it "Volcanic Slicer e Hammerer resolvem sozinhos e causam o dano certo" do
    puzzle = start([ [ 0, VOLCANIC_SLICER, MZONE, 0, UP ], [ 0, VOLCANIC_HAMMERER, MZONE, 1, UP ],
                     [ 0, VOLCANIC_SHELL, GRAVE, 0, UP ], [ 0, VOLCANIC_BLASTER, GRAVE, 1, UP ] ])
    idle = activate(puzzle, puzzle.next_prompt, VOLCANIC_SLICER)
    activate(puzzle, idle, VOLCANIC_HAMMERER)

    assert_only(puzzle, [ VOLCANIC_SLICER, VOLCANIC_HAMMERER ])
    assert_equal 8000 - 500 - 400, puzzle.lp(1)
  end

  it "Volcanic Shell no Cemitério paga 500 e traz outra Shell do Deck" do
    decks = [ { main: [ VOLCANIC_SHELL ] * 2 + [ DuelPuzzle::FILLER ] * 38 }, { main: [ DuelPuzzle::FILLER ] * 40 } ]
    puzzle = start([ [ 0, VOLCANIC_SHELL, GRAVE, 0, UP ] ], decks:)
    idle = puzzle.next_prompt
    in_hand = codes(puzzle, 0, HAND).count(VOLCANIC_SHELL)
    assert codes(puzzle, 0, DECK).include?(VOLCANIC_SHELL), "o teste precisa de uma Shell no Deck"
    activate(puzzle, idle, VOLCANIC_SHELL)

    assert_only(puzzle, [ VOLCANIC_SHELL ])
    assert_equal 7500, puzzle.lp(0)
    assert_equal in_hand + 1, codes(puzzle, 0, HAND).count(VOLCANIC_SHELL)
  end

  it "o gatilho opcional do Volcanic Rocket pergunta e, aceito, traz o Blaze Accelerator do Cemitério" do
    puzzle = start([ [ 0, VOLCANIC_ROCKET, HAND, 0, DOWN ], [ 0, BLAZE_ACCELERATOR, GRAVE, 0, UP ] ])
    idle = puzzle.next_prompt
    puzzle.choose(idle, command: "summon", index: idle[:summonable].index { |card| card[:code] == VOLCANIC_ROCKET })
    asked = puzzle.next_prompt
    assert_includes %i[select_effectyn select_chain], asked[:type], "o gatilho opcional tem que ser perguntado"
    drive(puzzle, asked, want: [ VOLCANIC_ROCKET ])

    assert_only(puzzle, [ VOLCANIC_ROCKET ])
    assert_includes codes(puzzle, 0, HAND), BLAZE_ACCELERATOR
  end

  it "recusar o gatilho do Volcanic Rocket não ativa nada" do
    puzzle = start([ [ 0, VOLCANIC_ROCKET, HAND, 0, DOWN ], [ 0, BLAZE_ACCELERATOR, GRAVE, 0, UP ] ])
    idle = puzzle.next_prompt
    puzzle.choose(idle, command: "summon", index: idle[:summonable].index { |card| card[:code] == VOLCANIC_ROCKET })
    drive(puzzle, puzzle.next_prompt)

    assert_only(puzzle, [])
    assert_includes codes(puzzle, 0, GRAVE), BLAZE_ACCELERATOR
  end

  it "Blaze Accelerator manda a Scattershot, destrói o alvo e o gatilho obrigatório dela resolve uma vez" do
    puzzle = start([ [ 0, BLAZE_ACCELERATOR, SZONE, 0, UP ], [ 0, VOLCANIC_SCATTERSHOT, HAND, 0, DOWN ],
                     [ 1, BLUE_EYES, MZONE, 0, UP ] ])
    activate(puzzle, puzzle.next_prompt, BLAZE_ACCELERATOR)

    assert_only(puzzle, [ BLAZE_ACCELERATOR, VOLCANIC_SCATTERSHOT ])
    assert_equal 7500, puzzle.lp(1)
    assert_empty codes(puzzle, 1, MZONE)
    assert_includes codes(puzzle, 0, GRAVE), VOLCANIC_SCATTERSHOT
  end

  it "com Mirror Force, Widespread Ruin e Dimension Wall baixadas, ativar só a Mirror Force não puxa as outras" do
    puzzle = start([ [ 1, MIRROR_FORCE, SZONE, 0, SET ], [ 1, WIDESPREAD_RUIN, SZONE, 1, SET ],
                     [ 1, DIMENSION_WALL, SZONE, 2, SET ], [ 0, DARK_MAGICIAN, MZONE, 0, UP ], [ 0, BLUE_EYES, MZONE, 1, UP ] ])
    puzzle.choose(puzzle.next_prompt, command: "end")
    idle = opponent_turn(puzzle)
    attack(puzzle, idle, BLUE_EYES, want: [ MIRROR_FORCE ])

    assert_only(puzzle, [ MIRROR_FORCE ])
    assert_empty codes(puzzle, 0, MZONE)
    assert_equal [ WIDESPREAD_RUIN, DIMENSION_WALL ], codes(puzzle, 1, SZONE)
  end

  it "a janela de ataque oferece as três armadilhas ao jogador, sem passar sozinha" do
    puzzle = start([ [ 1, MIRROR_FORCE, SZONE, 0, SET ], [ 1, WIDESPREAD_RUIN, SZONE, 1, SET ],
                     [ 1, DIMENSION_WALL, SZONE, 2, SET ], [ 0, DARK_MAGICIAN, MZONE, 0, UP ] ])
    puzzle.choose(puzzle.next_prompt, command: "end")
    idle = opponent_turn(puzzle)
    puzzle.choose(idle, command: "battle")
    battle = puzzle.next_prompt
    puzzle.choose(battle, command: "attack", index: 0)
    window = puzzle.next_prompt

    assert_equal [ :select_chain, 1 ], window.values_at(:type, :player)
    assert_equal [ MIRROR_FORCE, WIDESPREAD_RUIN, DIMENSION_WALL ].sort, window[:chains].pluck(:code).sort
  end

  it "Widespread Ruin destrói o atacante de maior ATK" do
    puzzle = start([ [ 1, WIDESPREAD_RUIN, SZONE, 0, SET ], [ 0, DARK_MAGICIAN, MZONE, 0, UP ], [ 0, BLUE_EYES, MZONE, 1, UP ] ])
    puzzle.choose(puzzle.next_prompt, command: "end")
    attack(puzzle, opponent_turn(puzzle), DARK_MAGICIAN, want: [ WIDESPREAD_RUIN ])

    assert_only(puzzle, [ WIDESPREAD_RUIN ])
    assert_equal [ DARK_MAGICIAN ], codes(puzzle, 0, MZONE)
  end

  it "Dimension Wall devolve o dano do ataque direto para quem atacou" do
    puzzle = start([ [ 1, DIMENSION_WALL, SZONE, 0, SET ], [ 0, DARK_MAGICIAN, MZONE, 0, UP ] ])
    puzzle.choose(puzzle.next_prompt, command: "end")
    attack(puzzle, opponent_turn(puzzle), DARK_MAGICIAN, want: [ DIMENSION_WALL ])

    assert_only(puzzle, [ DIMENSION_WALL ])
    assert_equal [ 5500, 8000 ], [ puzzle.lp(0), puzzle.lp(1) ]
  end

  it "Torrential Tribute destrói tudo e o Backfire do outro lado dispara uma vez" do
    puzzle = start([ [ 0, TORRENTIAL_TRIBUTE, SZONE, 0, SET ], [ 0, DARK_MAGICIAN, HAND, 0, DOWN ],
                     [ 1, BACKFIRE, SZONE, 0, UP ], [ 1, VOLCANIC_HAMMERER, MZONE, 0, UP ] ])
    idle = puzzle.next_prompt
    puzzle.choose(idle, command: "summon", index: 0)
    drive(puzzle, puzzle.next_prompt, want: [ TORRENTIAL_TRIBUTE ])

    assert_only(puzzle, [ TORRENTIAL_TRIBUTE, BACKFIRE ])
    assert_equal 7500, puzzle.lp(0)
    assert_empty codes(puzzle, 0, MZONE) + codes(puzzle, 1, MZONE)
  end

  it "dois Backfire disparam juntos, entram na ordem da engine e os dois resolvem" do
    puzzle = start([ [ 0, TORRENTIAL_TRIBUTE, SZONE, 0, SET ], [ 0, DARK_MAGICIAN, HAND, 0, DOWN ],
                     [ 1, BACKFIRE, SZONE, 0, UP ], [ 1, BACKFIRE, SZONE, 1, UP ],
                     [ 1, VOLCANIC_HAMMERER, MZONE, 0, UP ] ])
    idle = puzzle.next_prompt
    puzzle.choose(idle, command: "summon", index: 0)
    drive(puzzle, puzzle.next_prompt, want: [ TORRENTIAL_TRIBUTE ])

    assert_only(puzzle, [ TORRENTIAL_TRIBUTE, BACKFIRE, BACKFIRE ])
    assert_equal 7000, puzzle.lp(0)
  end

  it "quem escolhe a ordem decide qual Backfire vem primeiro, sem poder deixar de ativar" do
    seats = { 0 => GamePuzzle::HUMAN, 1 => GamePuzzle::HUMAN.dup.tap { |seat| seat.choose_order = true } }
    puzzle = start([ [ 0, TORRENTIAL_TRIBUTE, SZONE, 0, SET ], [ 0, DARK_MAGICIAN, HAND, 0, DOWN ],
                     [ 1, BACKFIRE, SZONE, 0, UP ], [ 1, BACKFIRE, SZONE, 1, UP ],
                     [ 1, VOLCANIC_HAMMERER, MZONE, 0, UP ] ], seats:)
    idle = puzzle.next_prompt
    puzzle.choose(idle, command: "summon", index: 0)
    puzzle.choose(puzzle.next_prompt, index: 0)
    prompt = puzzle.next_prompt

    assert_equal [ :select_chain, 1, true, [ BACKFIRE, BACKFIRE ] ], [ prompt[:type], prompt[:player], prompt[:forced], prompt[:chains].pluck(:code) ]
    drive(puzzle, prompt)
    assert_only(puzzle, [ TORRENTIAL_TRIBUTE, BACKFIRE, BACKFIRE ])
  end

  it "Mystical Space Typhoon em resposta destrói as Espadas, que não ficam no campo" do
    puzzle = start([ [ 0, SWORDS, HAND, 0, DOWN ], [ 1, MYSTICAL_SPACE_TYPHOON, SZONE, 0, SET ] ])
    activate(puzzle, puzzle.next_prompt, SWORDS, want: [ MYSTICAL_SPACE_TYPHOON ])

    assert_equal [ SWORDS, MYSTICAL_SPACE_TYPHOON ].sort, puzzle.activated.sort
    assert_not_includes codes(puzzle, 0, SZONE), SWORDS
    assert_includes codes(puzzle, 0, GRAVE), SWORDS
  end

  it "Heavy Storm destrói a Premature Burial e o monstro equipado vai junto" do
    puzzle = start([ [ 0, PREMATURE_BURIAL, HAND, 0, DOWN ], [ 0, DARK_MAGICIAN, GRAVE, 0, UP ], [ 0, HEAVY_STORM, HAND, 1, DOWN ] ])
    idle = activate(puzzle, puzzle.next_prompt, PREMATURE_BURIAL)
    assert_equal [ DARK_MAGICIAN ], codes(puzzle, 0, MZONE)
    assert_equal 7200, puzzle.lp(0)
    activate(puzzle, idle, HEAVY_STORM)

    assert_only(puzzle, [ PREMATURE_BURIAL, HEAVY_STORM ])
    assert_empty codes(puzzle, 0, MZONE)
    assert_empty codes(puzzle, 0, SZONE)
  end

  it "Monster Reborn traz o monstro do Cemitério do oponente" do
    puzzle = start([ [ 0, MONSTER_REBORN, HAND, 0, DOWN ], [ 1, BLUE_EYES, GRAVE, 0, UP ] ])
    activate(puzzle, puzzle.next_prompt, MONSTER_REBORN)

    assert_only(puzzle, [ MONSTER_REBORN ])
    assert_equal [ BLUE_EYES ], codes(puzzle, 0, MZONE)
  end

  it "Pot of Avarice devolve 5 monstros ao Deck e compra 2" do
    graveyard = [ VOLCANIC_SHELL, VOLCANIC_SLICER, VOLCANIC_BLASTER, VOLCANIC_ROCKET, VOLCANIC_COUNTER ]
    puzzle = start([ [ 0, POT_OF_AVARICE, HAND, 0, DOWN ], *graveyard.each_with_index.map { |code, index| [ 0, code, GRAVE, index, UP ] } ])
    idle = puzzle.next_prompt
    hand = codes(puzzle, 0, HAND).size
    activate(puzzle, idle, POT_OF_AVARICE, pick: ->(_) { (0...5).to_a })

    assert_only(puzzle, [ POT_OF_AVARICE ])
    assert_empty codes(puzzle, 0, GRAVE) - [ POT_OF_AVARICE ]
    assert_equal hand - 1 + 2, codes(puzzle, 0, HAND).size
  end

  it "Wild Fire destrói o Blaze Accelerator, todos os monstros e deixa a ficha" do
    puzzle = start([ [ 0, BLAZE_ACCELERATOR, SZONE, 0, UP ], [ 0, WILD_FIRE, HAND, 0, DOWN ],
                     [ 0, DARK_MAGICIAN, MZONE, 0, UP ], [ 1, BLUE_EYES, MZONE, 0, UP ] ])
    activate(puzzle, puzzle.next_prompt, WILD_FIRE)

    assert_only(puzzle, [ WILD_FIRE ])
    assert_equal 7500, puzzle.lp(0)
    assert_equal [ BLAZE_ACCELERATOR ], codes(puzzle, 0, GRAVE) & [ BLAZE_ACCELERATOR ]
    assert_equal 1, codes(puzzle, 0, MZONE).size
    assert_empty codes(puzzle, 1, MZONE)
  end

  it "o Solar Flare Dragon causa 500 na Fase Final de quem controla, uma vez por turno" do
    puzzle = start([ [ 0, SOLAR_FLARE_DRAGON, MZONE, 0, UP ] ])
    puzzle.choose(puzzle.next_prompt, command: "end")
    idle = puzzle.next_prompt
    puzzle.choose(idle, command: "end")
    puzzle.next_prompt

    assert_equal [ SOLAR_FLARE_DRAGON ], puzzle.resolved
    assert_equal 7500, puzzle.lp(1)
  end

  it "o Volcanic Counter no Cemitério devolve o dano de batalha quando há outro FOGO lá" do
    puzzle = start([ [ 1, VOLCANIC_COUNTER, GRAVE, 0, UP ], [ 1, VOLCANIC_SLICER, GRAVE, 1, UP ], [ 0, DARK_MAGICIAN, MZONE, 0, UP ] ])
    puzzle.choose(puzzle.next_prompt, command: "end")
    attack(puzzle, opponent_turn(puzzle), DARK_MAGICIAN, want: [ VOLCANIC_COUNTER ])

    assert_only(puzzle, [ VOLCANIC_COUNTER ])
    assert_equal [ 5500, 5500 ], [ puzzle.lp(0), puzzle.lp(1) ]
  end

  it "Big Bang Shot equipado soma 400 de ATK" do
    puzzle = start([ [ 0, BIG_BANG_SHOT, HAND, 0, DOWN ], [ 0, VOLCANIC_HAMMERER, MZONE, 0, UP ] ])
    activate(puzzle, puzzle.next_prompt, BIG_BANG_SHOT)

    assert_only(puzzle, [ BIG_BANG_SHOT ])
    assert_equal 2800, puzzle.query_location(0, MZONE)[0][:atk]
  end

  it "Morphing Jar virado descarta as duas mãos e cada um compra 5" do
    puzzle = start([ [ 0, MORPHING_JAR, MZONE, 0, DOWN ] ])
    idle = puzzle.next_prompt
    puzzle.choose(idle, command: "reposition", index: idle[:repositionable].index { |card| card[:code] == MORPHING_JAR })
    drive(puzzle, puzzle.next_prompt)

    assert_only(puzzle, [ MORPHING_JAR ])
    assert_equal [ 5, 5 ], [ codes(puzzle, 0, HAND).size, codes(puzzle, 1, HAND).size ]
  end
end
