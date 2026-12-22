require "test_helper"

class Duel::OfficialRulesTest < ActiveSupport::TestCase
  ALWAYS = Matches::ChainRules::Seat.new(chain_mode: "always", self_chain: true, choose_order: false, bot: false)
  HAND = Duel::Query::HAND
  MZONE = Duel::Query::MONSTERS
  SZONE = Duel::Query::SPELLS
  GRAVE = Duel::Query::GRAVE
  DECK = Duel::Query::DECK
  EXTRA = Duel::Query::EXTRA
  PZONE = 0x200
  UP = DuelPuzzle::FACE_UP_ATTACK
  DOWN = DuelPuzzle::FACE_DOWN_DEFENSE
  SET = 0xa
  DAMAGE_STEP_START = 113
  DAMAGE_STEP_END = 114

  POT_OF_GREED = 55_144_522
  DARK_HOLE = 53_129_443
  MST = 5_318_639
  RUSH_RECKLESSLY = 70_046_172
  BOOK_OF_MOON = 14_087_893
  MAGIC_JAMMER = 77_414_722
  SEVEN_TOOLS = 3_819_470
  SOLEMN_JUDGMENT = 41_420_027
  TRAP_HOLE = 4_206_964
  COMPULSORY = 94_192_409
  SKILL_DRAIN = 82_732_705
  DIMENSIONAL_PRISON = 70_342_110
  FIENDISH_CHAIN = 50_078_509
  EFFECT_VEILER = 97_268_402
  JINZO = 77_585_513
  PETEN = 52_624_755
  SANGAN = 511_002_631
  EXILED_FORCE = 74_131_780
  MAN_EATER_BUG = 54_652_250
  JUNK_SYNCHRON = 63_977_008
  JET_SYNCHRON = 9_742_784
  STARDUST_DRAGON = 44_508_094
  LEVIATHAN_DRAGON = 69_610_924
  KURIBANDIT = 16_404_809
  BLACK_ROSE = 73_580_471
  SPEED_WARRIOR = 9_365_703
  ODD_EYES = 16_178_681
  STARGAZER = 94_415_058
  TIMEGAZER = 20_409_757
  WHIP_SNAKE = 79_967_395
  SUMMONED_SKULL = 70_781_052
  CYBER_DRAGON = 70_095_154
  VORSE_RAIDER = 14_898_066
  LA_JINN = 97_590_747

  before { Duel::Engine.any_instance.expects(:record_error).never }

  def start(cards, **options) = GamePuzzle.new(cards, seats: { 0 => ALWAYS, 1 => ALWAYS }, **options).start

  def drive(puzzle, prompt, want: [], windows: [])
    want = want.dup
    loop do
      windows << [ prompt[:player], prompt[:chains].pluck(:code) ] if prompt[:type] == :select_chain
      case prompt[:type]
      when :select_chain then answer_chain(puzzle, prompt, want)
      when :select_effectyn then puzzle.choose(prompt, yes: want.delete(prompt[:code]).present?)
      when :select_card, :select_tribute then puzzle.choose(prompt, indexes: (0...prompt[:min]).to_a)
      when :select_unselect_card then puzzle.choose(prompt, index: prompt[:finishable] ? -1 : 0)
      when :select_option then puzzle.choose(prompt, index: 0)
      when :select_position then puzzle.choose(prompt, position: UP)
      else return prompt
      end
      prompt = puzzle.next_prompt
    end
  end

  def answer_chain(puzzle, prompt, want)
    index = prompt[:chains].index { |card| card[:code] == want.first }
    want.shift if index
    index ||= 0 if prompt[:forced]
    puzzle.choose(prompt, index: index || -1)
  end

  def command(puzzle, prompt, name, list, code, **options)
    index = prompt[list].index { |card| card[:code] == code }
    assert index, "a carta #{code} devia estar em #{list}"
    puzzle.choose(prompt, command: name, index:)
    drive(puzzle, puzzle.next_prompt, **options)
  end

  def idle(puzzle) = drive(puzzle, puzzle.next_prompt)

  def activate(puzzle, prompt, code, **) = command(puzzle, prompt, "activate", :activatable, code, **)

  def battle(puzzle)
    puzzle.choose(idle(puzzle), command: "end")
    puzzle.choose(idle(puzzle), command: "battle")
    idle(puzzle)
  end

  def attack(puzzle, code, **)
    command(puzzle, battle(puzzle), "attack", :attackable, code, **)
  end

  def codes(puzzle, team, location) = puzzle.query_location(team, location).compact.pluck(:code)
  def owners(puzzle) = puzzle.chain_log.select { |event| event[:type] == "chain" }.map { |event| event.values_at(:controller, :code) }

  describe "velocidade e ordem da corrente" do
    it "a Contra-Armadilha só aceita outra Contra-Armadilha em resposta" do
      windows = []
      duel = start([ [ 0, POT_OF_GREED, HAND, 0, DOWN ], [ 0, DARK_HOLE, HAND, 0, DOWN ], [ 0, MST, SZONE, 0, SET ], [ 0, SEVEN_TOOLS, SZONE, 1, SET ],
                     [ 1, MAGIC_JAMMER, SZONE, 0, SET ], [ 1, LA_JINN, HAND, 0, DOWN ] ])
      activate(duel, idle(duel), POT_OF_GREED, want: [ MAGIC_JAMMER ], windows:)

      assert_equal [ 1, [ MAGIC_JAMMER ] ], windows.first
      assert_equal [ 0, [ SEVEN_TOOLS ] ], windows.second
    end

    it "a corrente resolve de trás para a frente" do
      duel = start([ [ 0, VORSE_RAIDER, MZONE, 0, UP ], [ 0, RUSH_RECKLESSLY, HAND, 0, DOWN ], [ 1, COMPULSORY, SZONE, 0, SET ] ])
      activate(duel, idle(duel), RUSH_RECKLESSLY, want: [ COMPULSORY ])

      assert_equal [ [ RUSH_RECKLESSLY, COMPULSORY ], [ COMPULSORY, RUSH_RECKLESSLY ] ], [ duel.activated, duel.resolved ]
      assert_empty codes(duel, 0, MZONE)
    end

    it "destruir a magia em resposta não nega o efeito dela" do
      duel = start([ [ 0, POT_OF_GREED, HAND, 0, DOWN ], [ 1, MST, SZONE, 0, SET ] ])
      main = idle(duel)
      hand = codes(duel, 0, HAND).size
      activate(duel, main, POT_OF_GREED, want: [ MST ])

      assert_equal [ [ POT_OF_GREED, MST ], [] ], [ duel.activated, duel.negated ]
      assert_equal hand + 1, codes(duel, 0, HAND).size
    end

    it "a ativação negada não resolve, e o efeito negado resolve sem fazer nada" do
      jammed = start([ [ 0, POT_OF_GREED, HAND, 0, DOWN ], [ 1, MAGIC_JAMMER, SZONE, 0, SET ] ])
      main = idle(jammed)
      hand = codes(jammed, 0, HAND).size
      activate(jammed, main, POT_OF_GREED, want: [ MAGIC_JAMMER ])
      assert_equal [ [ POT_OF_GREED ], hand - 1 ], [ jammed.negated, codes(jammed, 0, HAND).size ]

      drained = start([ [ 0, SKILL_DRAIN, SZONE, 0, UP ], [ 0, MAN_EATER_BUG, MZONE, 0, DOWN ], [ 1, VORSE_RAIDER, MZONE, 0, UP ] ])
      command(drained, idle(drained), "reposition", :repositionable, MAN_EATER_BUG)
      assert_equal [ [ MAN_EATER_BUG ], [ VORSE_RAIDER ] ], [ drained.activated, codes(drained, 1, MZONE) ]
    end
  end

  describe "gatilhos ao mesmo tempo" do
    let(:hole) { [ 0, DARK_HOLE, HAND, 0, DOWN ] }

    it "entram primeiro os obrigatórios de quem está na vez, depois os do oponente" do
      duel = start([ hole, [ 0, SANGAN, MZONE, 0, UP ], [ 1, SANGAN, MZONE, 0, UP ] ])
      activate(duel, idle(duel), DARK_HOLE)

      assert_equal [ [ 0, DARK_HOLE ], [ 0, SANGAN ], [ 1, SANGAN ] ], owners(duel)
    end

    it "o obrigatório do oponente entra antes do opcional de quem está na vez" do
      duel = start([ hole, [ 0, PETEN, MZONE, 0, UP ], [ 0, PETEN, HAND, 0, DOWN ], [ 1, SANGAN, MZONE, 0, UP ] ])
      activate(duel, idle(duel), DARK_HOLE, want: [ PETEN ])

      assert_equal [ [ 0, DARK_HOLE ], [ 1, SANGAN ], [ 0, PETEN ] ], owners(duel)
    end
  end

  describe "o momento certo" do
    it "o efeito opcional de 'quando' perde o momento se a carta foi tributo; o obrigatório não perde" do
      tribute = ->(code) do
        duel = start([ [ 0, code, MZONE, 0, UP ], [ 0, code, HAND, 0, DOWN ], [ 0, SUMMONED_SKULL, HAND, 1, DOWN ] ])
        command(duel, idle(duel), "summon", :summonable, SUMMONED_SKULL, want: [ code ])
        assert_equal [ SUMMONED_SKULL ], codes(duel, 0, MZONE)
        duel.activated
      end

      assert_empty tribute.call(PETEN)
      assert_equal [ SANGAN ], tribute.call(SANGAN)
    end

    it "o efeito de 'se' não perde o momento: o Regulador usado na Sincro ainda ativa" do
      duel = start([ [ 0, JET_SYNCHRON, MZONE, 0, UP ], [ 0, SUMMONED_SKULL, MZONE, 1, UP ], [ 0, BLACK_ROSE, EXTRA, 0, DOWN ] ],
                   decks: [ { main: [ JUNK_SYNCHRON, *[ DuelPuzzle::FILLER ] * 39 ], extra: [] }, { main: [ DuelPuzzle::FILLER ] * 40, extra: [] } ])
      command(duel, idle(duel), "spsummon", :spsummonable, BLACK_ROSE, want: [ JET_SYNCHRON ])

      assert_includes duel.activated, JET_SYNCHRON
    end

    it "quem invocou pode usar o efeito do monstro antes de o oponente responder à invocação" do
      windows = []
      duel = start([ [ 0, EXILED_FORCE, HAND, 0, DOWN ], [ 1, VORSE_RAIDER, MZONE, 0, UP ], [ 1, TRAP_HOLE, SZONE, 0, SET ] ])
      command(duel, idle(duel), "summon", :summonable, EXILED_FORCE, want: [ EXILED_FORCE ], windows:)

      assert_includes windows, [ 0, [ EXILED_FORCE ] ]
      assert_equal [ [ EXILED_FORCE ], [] ], [ duel.activated, codes(duel, 1, MZONE) ]
    end

    it "a invocação negada não acontece e gasta a Invocação-Normal do turno" do
      duel = start([ [ 0, VORSE_RAIDER, HAND, 0, DOWN ], [ 0, LA_JINN, HAND, 1, DOWN ], [ 1, SOLEMN_JUDGMENT, SZONE, 0, SET ] ])
      main = command(duel, idle(duel), "summon", :summonable, VORSE_RAIDER, want: [ SOLEMN_JUDGMENT ])

      assert_equal [ [], [ VORSE_RAIDER ], 4000, [] ], [ codes(duel, 0, MZONE), codes(duel, 0, GRAVE), duel.lp(1), main[:summonable] ]
    end
  end

  describe "a batalha" do
    it "na Etapa de Dano só entram mudança de ATK e DEF e Contra-Armadilha" do
      windows = { false => [], true => [] }
      duel = start([ [ 1, VORSE_RAIDER, MZONE, 0, UP ], [ 1, RUSH_RECKLESSLY, SZONE, 0, SET ], [ 1, MST, SZONE, 1, SET ],
                     [ 0, LA_JINN, MZONE, 0, UP ], [ 0, TRAP_HOLE, SZONE, 0, SET ] ])
      duel.choose(battle(duel), command: "attack", index: 0)
      inside = false
      loop do
        prompt = duel.next_prompt
        break if prompt[:type] == :select_battlecmd

        inside = (inside || duel.messages.any? { |message| message.type == DAMAGE_STEP_START }) && duel.messages.none? { |message| message.type == DAMAGE_STEP_END }
        windows[inside] |= prompt[:chains].pluck(:code) if prompt[:type] == :select_chain && prompt[:player] == 1
        duel.choose(prompt, prompt[:type] == :select_chain ? { index: -1 } : { indexes: [ 0 ] })
      end

      assert_equal [ [ MST, RUSH_RECKLESSLY ].sort, [ RUSH_RECKLESSLY ] ], [ windows[false].sort, windows[true] ]
    end

    it "o monstro virado pelo ataque ativa o efeito de virar mesmo destruído na batalha" do
      duel = start([ [ 1, VORSE_RAIDER, MZONE, 0, UP ], [ 0, MAN_EATER_BUG, MZONE, 0, DOWN ] ])
      attack(duel, VORSE_RAIDER)

      assert_equal [ [ [ 0, MAN_EATER_BUG ] ], [], [] ], [ owners(duel), codes(duel, 0, MZONE), codes(duel, 1, MZONE) ]
    end

    it "se o alvo sai do campo, o atacante escolhe de novo" do
      duel = start([ [ 1, VORSE_RAIDER, MZONE, 0, UP ], [ 0, LA_JINN, MZONE, 0, UP ], [ 0, SPEED_WARRIOR, MZONE, 1, UP ], [ 0, COMPULSORY, SZONE, 0, SET ] ])
      duel.choose(battle(duel), command: "attack", index: 0)
      targets = []
      loop do
        prompt = duel.next_prompt
        break if prompt[:type] == :select_battlecmd

        wanted = targets.one? ? LA_JINN : nil
        case prompt[:type]
        when :select_card
          code = prompt[:player] == 1 && targets.empty? ? LA_JINN : wanted
          targets << prompt[:cards].pluck(:code) if prompt[:player] == 1
          duel.choose(prompt, indexes: [ prompt[:cards].index { |card| card[:code] == code } || 0 ])
        when :select_chain then answer_chain(duel, prompt, [ COMPULSORY ])
        else duel.choose(prompt, yes: true)
        end
      end

      assert_equal [ [ LA_JINN, SPEED_WARRIOR ], [ SPEED_WARRIOR ] ], targets
      assert_equal [ [], 7000 ], [ codes(duel, 0, MZONE), duel.lp(0) ]
    end
  end

  describe "cartas novas com as antigas" do
    it "o Jinzo impede as armadilhas novas" do
      offered = ->(attacker) do
        windows = []
        duel = start([ [ 1, attacker, MZONE, 0, UP ], [ 0, FIENDISH_CHAIN, SZONE, 0, SET ], [ 0, DIMENSIONAL_PRISON, SZONE, 1, SET ] ])
        attack(duel, attacker, windows:)
        windows.select { |player, _| player.zero? }.flat_map(&:last).uniq.sort
      end

      assert_equal [ FIENDISH_CHAIN, DIMENSIONAL_PRISON ], offered.call(CYBER_DRAGON)
      assert_empty offered.call(JINZO)
    end

    it "o efeito negado de um Xyz gasta a matéria e não faz nada" do
      power = ->(want) do
        duel = start([ [ 0, KURIBANDIT, MZONE, 0, UP ], [ 0, KURIBANDIT, MZONE, 1, UP ], [ 0, LEVIATHAN_DRAGON, EXTRA, 0, DOWN ], [ 1, EFFECT_VEILER, HAND, 0, DOWN ] ])
        activate(duel, command(duel, idle(duel), "spsummon", :spsummonable, LEVIATHAN_DRAGON), LEVIATHAN_DRAGON, want:)
        dragon = duel.query_location(0, MZONE).compact.first
        [ duel.activated, dragon[:atk], dragon[:overlay].size ]
      end

      assert_equal [ [ LEVIATHAN_DRAGON ], 2500, 1 ], power.call([])
      assert_equal [ [ LEVIATHAN_DRAGON, EFFECT_VEILER ], 2000, 1 ], power.call([ EFFECT_VEILER ])
    end

    it "a matéria que sai do Xyz não conta como carta mandada do campo" do
      duel = start([ [ 0, SANGAN, MZONE, 0, UP ], [ 0, SANGAN, MZONE, 1, UP ], [ 0, LEVIATHAN_DRAGON, EXTRA, 0, DOWN ] ])
      main = command(duel, idle(duel), "spsummon", :spsummonable, LEVIATHAN_DRAGON)
      activate(duel, main, LEVIATHAN_DRAGON)

      assert_equal [ [ LEVIATHAN_DRAGON ], [ SANGAN ] ], [ duel.activated, codes(duel, 0, GRAVE) ]
    end

    it "a Sincro pede a soma exata dos níveis, com um Regulador" do
      offered = ->(*codes) do
        field = codes.each_with_index.map { |code, index| [ 0, code, MZONE, index, UP ] }
        idle(start([ *field, [ 0, STARDUST_DRAGON, EXTRA, 0, DOWN ] ]))[:spsummonable].pluck(:code)
      end

      assert_equal [ STARDUST_DRAGON ], offered.call(JUNK_SYNCHRON, CYBER_DRAGON)
      assert_empty offered.call(JUNK_SYNCHRON, SUMMONED_SKULL)
      assert_empty offered.call(LA_JINN, VORSE_RAIDER)
    end

    it "o monstro Pêndulo com a face para cima no Extra volta pela Invocação-Pêndulo" do
      duel = start([ [ 0, STARGAZER, HAND, 0, DOWN ], [ 0, TIMEGAZER, HAND, 1, DOWN ], [ 0, WHIP_SNAKE, HAND, 2, DOWN ], [ 0, ODD_EYES, EXTRA, 0, UP ] ], pendulum: true)
      main = [ STARGAZER, TIMEGAZER ].reduce(idle(duel)) { |prompt, code| activate(duel, prompt, code) }
      duel.choose(main, command: "spsummon", index: main[:spsummonable].index { |card| card[:location] == SZONE })

      assert_equal [ ODD_EYES, WHIP_SNAKE ], (duel.next_prompt[:selectable].pluck(:code) - [ DuelPuzzle::FILLER ]).sort
    end
  end
end
