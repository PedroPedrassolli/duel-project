require "test_helper"

class Matches::ZoneChoiceTest < ActiveSupport::TestCase
  HAND = Duel::Query::HAND
  MZONE = Duel::Query::MONSTERS
  SZONE = Duel::Query::SPELLS
  EXTRA = Duel::Query::EXTRA
  UP = DuelPuzzle::FACE_UP_ATTACK
  DOWN = DuelPuzzle::FACE_DOWN_DEFENSE
  SET = 0xa

  GEMINI_ELF = 69_140_098
  VORSE_RAIDER = 14_898_066
  POT_OF_GREED = 55_144_522
  POLYMERIZATION = 24_094_653
  LINK_SPIDER = 98_978_921
  PROXY_DRAGON = 22_862_454
  LANPHORHYNCHUS = 77_637_979
  DECODE_TALKER = 1_861_629
  CASPAR = 32_841_045
  BLUE_SKY = 20_537_097
  IMPERMANENCE = 10_045_474
  BLACK_ROSE = 73_580_471
  JUNK_SYNCHRON = 63_977_008
  BLUE_EYES = 89_631_139

  def start(cards, links: true, **options) = GamePuzzle.new(cards, links:, **options).start

  def summon(puzzle, code = GEMINI_ELF, command: "summon", list: :summonable)
    prompt = puzzle.next_prompt
    puzzle.choose(prompt, command:, index: prompt[list].index { |card| card[:code] == code })
    puzzle.next_prompt
  end

  def hand(*codes) = codes.each_with_index.map { |code, index| [ 0, code, HAND, index, DOWN ] }

  def asked(prompt) = (prompt[:suggested] if prompt[:type] == :select_place)

  describe "quando o jogo pergunta a zona" do
    it "não pergunta se nenhuma zona muda nada, com Link na mesa ou sem" do
      assert_nil asked(summon(start(hand(GEMINI_ELF))))
      assert_nil asked(summon(start(hand(GEMINI_ELF) + [ [ 0, 41_999_284, MZONE, 0, UP ] ])))
      assert_nil asked(summon(start(hand(GEMINI_ELF), links: false)))
    end

    it "pergunta quando um Link aponta para parte das zonas, e sugere a que o seu aponta" do
      prompt = summon(start(hand(GEMINI_ELF) + [ [ 0, LANPHORHYNCHUS, MZONE, 5, UP ] ]))

      assert_equal [ GEMINI_ELF, [ 0, MZONE, 2 ] ], prompt.values_at(:placing, :suggested)
    end

    it "foge da zona que o Link do rival aponta" do
      prompt = summon(start(hand(GEMINI_ELF) + [ [ 1, 53_413_628, MZONE, 5, UP ] ]))
      zones = Duel::LinkArrows.zones(1, 5, 0x82)

      assert_includes zones, [ 0, 3 ]
      assert_equal [ 0, MZONE, 2 ], asked(prompt)
    end

    it "pergunta sempre para o Link, e sugere a zona de onde ele aponta para mais zonas vazias" do
      cards = [ [ 0, GEMINI_ELF, MZONE, 0, UP ], [ 0, VORSE_RAIDER, MZONE, 1, UP ], [ 0, LINK_SPIDER, EXTRA, 0, DOWN ] ]
      puzzle = start(cards)
      prompt = summon(puzzle, LINK_SPIDER, command: "spsummon", list: :spsummonable)
      puzzle.choose(prompt, index: prompt[:selectable].index { |card| card[:code] == GEMINI_ELF })

      assert_equal [ 0, MZONE, 6 ], asked(puzzle.next_prompt)
    end

    it "entre a zona comum e a extra, sugere a comum e deixa a extra para o próximo Link" do
      puzzle = start([ [ 0, JUNK_SYNCHRON, MZONE, 0, UP ], [ 0, GEMINI_ELF, MZONE, 1, UP ], [ 0, BLACK_ROSE, EXTRA, 0, DOWN ] ])
      prompt = summon(puzzle, BLACK_ROSE, command: "spsummon", list: :spsummonable)
      while prompt[:type] == :select_unselect_card
        puzzle.choose(prompt, index: prompt[:finishable] ? -1 : 0)
        prompt = puzzle.next_prompt
      end

      assert_equal [ 0, MZONE, 2 ], asked(prompt)
    end
  end

  describe "colunas" do
    it "pergunta com carta de coluna na mão ou no campo, mesmo num duelo sem Link" do
      assert_equal [ 0, MZONE, 2 ], asked(summon(start(hand(CASPAR), links: false), CASPAR))
      assert_equal [ 0, MZONE, 2 ], asked(summon(start(hand(GEMINI_ELF, BLUE_SKY), links: false)))
      assert_equal [ 0, SZONE, 2 ], asked(set(start(hand(IMPERMANENCE), links: false), IMPERMANENCE))
      assert_equal [ 0, SZONE, 2 ], asked(set(start(hand(POT_OF_GREED) + [ [ 0, CASPAR, MZONE, 0, UP ] ], links: false), POT_OF_GREED))
    end

    it "a armadilha de coluna parada na mão não atrapalha as outras cartas" do
      assert_nil asked(summon(start(hand(GEMINI_ELF, IMPERMANENCE), links: false)))
    end

    it "não entrega a carta que o rival ainda não mostrou" do
      assert_nil asked(summon(start(hand(GEMINI_ELF) + [ [ 1, IMPERMANENCE, SZONE, 0, SET ], [ 1, CASPAR, HAND, 0, DOWN ] ], links: false)))
      assert_equal [ 0, MZONE, 2 ], asked(summon(start(hand(GEMINI_ELF) + [ [ 1, CASPAR, MZONE, 0, UP ] ], links: false)))
    end

    def set(puzzle, code) = summon(puzzle, code, command: "sset", list: :ssetable)
  end

  it "o computador põe na zona sugerida sem perguntar" do
    robots = { 0 => Matches::ChainRules::Seat.new(chain_mode: "auto", bot: true), 1 => GamePuzzle::HUMAN }
    puzzle = start(hand(GEMINI_ELF) + [ [ 0, LANPHORHYNCHUS, MZONE, 6, UP ] ], seats: robots)
    summon(puzzle)

    assert_equal GEMINI_ELF, puzzle.query_location(0, MZONE)[2][:code]
  end
end
