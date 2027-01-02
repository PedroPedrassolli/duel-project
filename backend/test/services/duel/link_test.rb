require "test_helper"

class Duel::LinkTest < ActiveSupport::TestCase
  HAND = Duel::Query::HAND
  MZONE = Duel::Query::MONSTERS
  EXTRA = Duel::Query::EXTRA
  GRAVE = Duel::Query::GRAVE
  UP = DuelPuzzle::FACE_UP_ATTACK
  DOWN = DuelPuzzle::FACE_DOWN_DEFENSE

  GEMINI_ELF = 69_140_098
  BLUE_EYES = 89_631_139
  LINK_SPIDER = 98_978_921
  PROXY_DRAGON = 22_862_454
  CODE_TALKER = 53_413_628
  DECODE_TALKER = 1_861_629
  FIREWALL = 5_043_010
  STARDUST = 44_508_094
  JUNK_SYNCHRON = 63_977_008
  SPEED_WARRIOR = 9_365_703
  BOOK_OF_MOON = 14_087_893
  LOW_SCALE = 15_146_890
  HIGH_SCALE = 51_531_505
  ODD_EYES = 16_178_681
  OFFERINGS = 19_230_407

  before { Duel::Engine.any_instance.expects(:record_error).never }

  def start(cards, **options) = GamePuzzle.new(cards, links: true, **options).start

  def field(*codes) = codes.each_with_index.map { |code, zone| [ 0, code, MZONE, zone, UP ] }

  def special_summon(puzzle, prompt, code)
    puzzle.choose(prompt, command: "spsummon", index: prompt[:spsummonable].index { |card| card[:code] == code })
    puzzle.next_prompt
  end

  def pick(puzzle, prompt, code)
    puzzle.choose(prompt, index: prompt[:selectable].index { |card| card[:code] == code })
    puzzle.next_prompt
  end

  def zones(prompt) = Matches::AutoPlace.free(prompt).map { |_team, _location, sequence| sequence }.sort

  def place(puzzle, prompt, sequence)
    puzzle.choose(prompt, places: [ 0, MZONE, sequence ])
    puzzle.next_prompt
  end

  def view(puzzle, team = 0) = Duel::View.new(puzzle, team).to_h(turn: 1, turn_team: 0, phase: 0x04, prompt: nil, prompt_team: 0)

  describe "de onde e para onde" do
    it "o Link sai do Extra só para a zona adicional ou para onde um Link aponta" do
      puzzle = start([ [ 0, GEMINI_ELF, MZONE, 4, UP ], [ 0, PROXY_DRAGON, MZONE, 2, UP ], [ 0, LINK_SPIDER, EXTRA, 0, DOWN ] ])
      prompt = pick(puzzle, special_summon(puzzle, puzzle.next_prompt, LINK_SPIDER), GEMINI_ELF)

      assert_equal [ :select_place, LINK_SPIDER, [ 1, 3, 5, 6 ] ], [ prompt[:type], prompt[:placing], zones(prompt) ]
      place(puzzle, prompt, 5)
      assert_equal LINK_SPIDER, puzzle.query_location(0, MZONE)[5][:code]
    end

    it "com uma zona adicional tomada por ele, o segundo Link só entra onde o primeiro aponta" do
      puzzle = start([ [ 0, GEMINI_ELF, MZONE, 4, UP ], [ 0, DECODE_TALKER, MZONE, 5, UP ], [ 0, LINK_SPIDER, EXTRA, 0, DOWN ] ])
      prompt = pick(puzzle, special_summon(puzzle, puzzle.next_prompt, LINK_SPIDER), GEMINI_ELF)

      assert_equal [ 0, 2 ], zones(prompt)
    end

    it "Sincro, Fusão e Xyz continuam indo para qualquer zona" do
      puzzle = start(field(JUNK_SYNCHRON, BLUE_EYES) + [ [ 0, 73_580_471, EXTRA, 0, DOWN ] ])
      puzzle.next_prompt
      free = Matches::AutoPlace.free({ player: 0, flag: ~0x7f & 0xffffffff }).map(&:last)

      assert_equal [ 2, 1, 3, 0, 4, 5, 6 ], free
    end

    it "sem a regra, a mesa segue com cinco zonas e o Link nem aparece para invocar" do
      puzzle = GamePuzzle.new([ [ 0, GEMINI_ELF, MZONE, 4, UP ], [ 0, LINK_SPIDER, EXTRA, 0, DOWN ] ]).start
      puzzle.next_prompt

      assert_equal [ 5, false ], [ view(puzzle)[:sides][0][:monsters].size, view(puzzle).key?(:links) ]
      assert_not_predicate puzzle, :links?
    end
  end

  describe "matérias" do
    it "um Link 2 vale 1 ou 2: com mais dois monstros faz um Link 4" do
      puzzle = start([ [ 0, CODE_TALKER, MZONE, 5, UP ], *field(GEMINI_ELF, BLUE_EYES), [ 0, FIREWALL, EXTRA, 0, DOWN ] ])
      prompt = special_summon(puzzle, puzzle.next_prompt, FIREWALL)
      [ CODE_TALKER, GEMINI_ELF ].each { |code| prompt = pick(puzzle, prompt, code) }

      assert_equal [ :select_unselect_card, false ], prompt.values_at(:type, :finishable)
      prompt = pick(puzzle, prompt, BLUE_EYES)
      prompt = place(puzzle, prompt, 5) if prompt[:type] == :select_place
      assert_equal [ :select_idlecmd, FIREWALL ], [ prompt[:type], puzzle.query_location(0, MZONE)[5][:code] ]
      assert_equal [ CODE_TALKER, GEMINI_ELF, BLUE_EYES ].sort, puzzle.query_location(0, GRAVE).pluck(:code).sort
    end

    it "dois monstros comuns não fazem um Link 3, e um Link 2 com um comum faz" do
      few = start([ *field(GEMINI_ELF, BLUE_EYES), [ 0, DECODE_TALKER, EXTRA, 0, DOWN ] ])
      enough = start([ [ 0, CODE_TALKER, MZONE, 5, UP ], *field(ODD_EYES), [ 0, DECODE_TALKER, EXTRA, 0, DOWN ] ])

      assert_equal [ [], [ DECODE_TALKER ] ], [ few, enough ].map { |puzzle| puzzle.next_prompt[:spsummonable].pluck(:code) }
    end
  end

  describe "sem DEF nem defesa" do
    it "o Link nunca muda de posição, e o Livro da Lua não acha ele como alvo" do
      cards = [ [ 0, BOOK_OF_MOON, HAND, 0, DOWN ], [ 1, CODE_TALKER, MZONE, 2, UP ] ]
      alone = start([ [ 0, PROXY_DRAGON, MZONE, 2, UP ], *cards ]).next_prompt
      beside = start([ [ 0, PROXY_DRAGON, MZONE, 2, UP ], [ 0, GEMINI_ELF, MZONE, 0, UP ], *cards ]).next_prompt

      assert_equal [ [], [] ], [ alone[:repositionable], alone[:activatable].select { |card| card[:code] == BOOK_OF_MOON } ]
      assert_equal [ [ GEMINI_ELF ], [ BOOK_OF_MOON ] ], [ beside[:repositionable].pluck(:code), beside[:activatable].pluck(:code) ]
    end

    it "a mesa e a ficha dão o número de Link e as setas, sem DEF nem nível" do
      puzzle = start([ [ 0, DECODE_TALKER, MZONE, 5, UP ], [ 0, GEMINI_ELF, MZONE, 0, UP ] ])
      puzzle.next_prompt
      seen = view(puzzle)[:sides][0][:monsters]

      assert_equal [ true, 7 ], [ view(puzzle)[:links], seen.size ]
      assert_equal [ 2800, 2300 ], seen[5].values_at(:atk, :base_atk)
      assert_empty seen[5].keys & %i[def base_def level]
      assert_equal 900, seen[0][:def]
      assert_equal({ link: 3, arrows: 0x85 }, Duel::CardSummary.call(DECODE_TALKER).slice(:link, :arrows, :level, :def, :scale))
    end
  end

  describe "Pêndulo no duelo com Link" do
    def pendulum_choices(*links)
      cards = [ LOW_SCALE, HIGH_SCALE, OFFERINGS ].each_with_index.map { |code, index| [ 0, code, HAND, index, DOWN ] }
      puzzle = start([ *cards, [ 0, ODD_EYES, MZONE, 0, UP ], *links ], pendulum: true)
      prompt = activate(puzzle, puzzle.next_prompt, OFFERINGS)
      puzzle.choose(prompt, indexes: [ prompt[:cards].index { |card| card[:code] == ODD_EYES } ])
      prompt = [ LOW_SCALE, HIGH_SCALE ].reduce(puzzle.next_prompt) { |idle, code| activate(puzzle, idle, code) }
      assert_equal [ ODD_EYES ], puzzle.query_location(0, EXTRA).pluck(:code)
      puzzle.choose(prompt, command: "spsummon", index: prompt[:spsummonable].index { |card| card[:location] == Duel::Query::SPELLS })
      puzzle.next_prompt[:selectable].pluck(:location).uniq.sort
    end

    def activate(puzzle, prompt, code)
      puzzle.choose(prompt, command: "activate", index: prompt[:activatable].index { |card| card[:code] == code })
      puzzle.next_prompt
    end

    it "volta do Extra enquanto houver zona adicional livre ou zona sua apontada" do
      assert_equal [ HAND, EXTRA ], pendulum_choices
      assert_equal [ HAND, EXTRA ], pendulum_choices([ 0, DECODE_TALKER, MZONE, 5, UP ])
    end

    it "com a zona adicional tomada por quem não aponta para baixo, só saem os da mão" do
      assert_equal [ HAND ], pendulum_choices([ 0, PROXY_DRAGON, MZONE, 5, UP ])
    end
  end
end
