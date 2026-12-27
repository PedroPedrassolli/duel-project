require "test_helper"

class Duel::GroupSearchTest < ActiveSupport::TestCase
  DESKBOT_BASE = 12_215_894
  DESKBOTS = [ 94_693_857, 59_368_956, 75_944_053, 22_227_683, 10_117_149, 55_106_249, 97_588_916, 24_573_625 ].freeze
  DESKBOT_009 = 25_494_711
  LEKUNGA = 62_543_393
  COLORED_FISH = 23_771_716
  DRAGONS_MIRROR = 71_490_127
  FIVE_HEADED_DRAGON = 99_267_150
  DRAGONS = [ 62_762_898, 11_091_375, 17_658_803, 93_346_024, 88_819_587, 28_279_543, 76_704_943, 75_356_564, 89_832_901, 67_494_157 ].freeze
  POLYMERIZATION = 24_094_653
  GAIA = 6_368_038
  CURSE_OF_DRAGON = 28_279_543
  GAIA_CHAMPION = 66_889_139
  FACE_UP = DuelPuzzle::FACE_UP_ATTACK

  before { Duel::Engine.any_instance.expects(:record_error).never }

  def in_grave(codes) = codes.each_with_index.map { |code, index| [ 0, code, Duel::Query::GRAVE, index, FACE_UP ] }

  def run_lua(script) = DuelPuzzle.new([]).start.then { |duel| duel.send(:as_current) { duel.send(:load_script, script, "test.lua") } }

  it "a carta que pede 9 nomes diferentes só aparece quando eles existem, sem testar milhões de ordens" do
    base = [ 0, DESKBOT_BASE, Duel::Query::SPELLS, 5, FACE_UP ]
    offered = ->(codes) { DuelPuzzle.new([ base, *in_grave(codes) ]).start.next_prompt[:activatable].pluck(:code) }

    assert_empty offered.call(DESKBOTS * 3)
    assert_equal [ DESKBOT_BASE ], offered.call([ *DESKBOTS, DESKBOT_009 ])
  end

  it "o jogador escolhe, desiste de uma carta e fecha o custo com a quantidade certa" do
    duel = DuelPuzzle.new([ [ 0, LEKUNGA, Duel::Query::MONSTERS, 0, FACE_UP ], *in_grave([ COLORED_FISH ] * 3) ]).start
    duel.choose(duel.next_prompt, command: "activate", index: 0)
    [ 0, 2, 0, 0 ].each do |index|
      prompt = duel.next_prompt
      assert_equal [ :select_unselect_card, 3 ], [ prompt[:type], prompt[:selectable].size + prompt[:unselectable].size ]
      duel.choose(prompt, index:)
    end
    duel.next_prompt

    assert_equal [ 2, 1 ], [ Duel::Query::BANISHED, Duel::Query::GRAVE ].map { |place| duel.query_location(0, place).compact.size }
  end

  it "acha o mesmo que testar todas as combinações" do
    run_lua(<<~LUA)
      local group = Duel.GetFieldGroup(0, LOCATION_DECK, 0):RandomSelect(0, 7)
      local cards = {}
      for card in group:Iter() do cards[#cards + 1] = card:GetCardID() end
      for min = 1, 4 do
        for max = min, 4 do
          for wanted = 0, 40 do
            local expected = false
            for mask = 1, (1 << #cards) - 1 do
              local count, sum = 0, 0
              for index, id in ipairs(cards) do
                if mask & (1 << (index - 1)) > 0 then count, sum = count + 1, sum + id * id end
              end
              expected = expected or (count >= min and count <= max and sum % 41 == wanted)
            end
            local check = function(chosen) return chosen:GetSum(function(card) return card:GetCardID() ^ 2 // 1 | 0 end) % 41 == wanted end
            assert(Auxiliary.SelectUnselectGroup(group, nil, 0, min, max, check, 0) == expected, min .. " " .. max .. " " .. wanted)
          end
        end
      end
    LUA
  end

  it "na fusão, só oferece quem ainda completa os materiais" do
    hand = [ POLYMERIZATION, GAIA, GAIA, CURSE_OF_DRAGON ].map { |code| [ 0, code, Duel::Query::HAND, 0, FACE_UP ] }
    duel = DuelPuzzle.new(hand, decks: [ { main: [ DuelPuzzle::FILLER ] * 40, extra: [ GAIA_CHAMPION ] }, { main: [ DuelPuzzle::FILLER ] * 40 } ]).start
    duel.choose(duel.next_prompt, command: "activate", index: 0)
    duel.choose(duel.next_prompt, indexes: [ 0 ])
    prompt = duel.next_prompt
    offered = prompt[:selectable].pluck(:code)
    assert_equal [ GAIA, GAIA, CURSE_OF_DRAGON ], offered.sort

    duel.choose(prompt, index: offered.index(GAIA))
    assert_equal [ CURSE_OF_DRAGON ], duel.next_prompt[:selectable].pluck(:code)
  end

  describe "fusão de cinco dragões com a Dragon's Mirror" do
    let(:monsters) { [] }
    let(:duel) do
      cards = [ [ 0, DRAGONS_MIRROR, Duel::Query::HAND, 0, FACE_UP ], *monsters, *in_grave(DRAGONS) ]
      deck = { main: [ DuelPuzzle::FILLER ] * 40 }
      DuelPuzzle.new(cards, decks: [ { **deck, extra: [ FIVE_HEADED_DRAGON ] }, deck ]).start
    end

    describe "sem lugar na mesa" do
      let(:monsters) { Array.new(5) { |zone| [ 0, DuelPuzzle::FILLER, Duel::Query::MONSTERS, zone, FACE_UP ] } }

      it "testa cada grupo de cinco uma vez só, e não em todas as ordens" do
        duel.send(:as_current) { duel.send(:load_script, <<~LUA, "test.lua") }
          local goal, tested = Fusion.CheckMixGoal, {}
          function Fusion.CheckMixGoal(player, chosen, ...)
            local sum = chosen:GetSum(function(card) return 1 << card:GetSequence() end)
            assert(#chosen == 5 and not tested[sum], "grupo repetido")
            tested[sum] = true
            return goal(player, chosen, ...)
          end
        LUA

        refute_includes duel.next_prompt[:activatable].pluck(:code), DRAGONS_MIRROR
      end
    end

    it "o jogador escolhe, desiste de um dragão e invoca com outros cinco" do
      duel.choose(duel.next_prompt, command: "activate", index: 0)
      duel.choose(duel.next_prompt, indexes: [ 0 ])
      [ 0, 9, *[ 1 ] * 5 ].each do |index|
        prompt = duel.next_prompt
        assert_equal [ :select_unselect_card, 10 ], [ prompt[:type], prompt[:selectable].size + prompt[:unselectable].size ]
        duel.choose(prompt, index:)
      end
      duel.choose(duel.next_prompt, position: FACE_UP)
      duel.next_prompt

      assert_equal [ FIVE_HEADED_DRAGON ], duel.query_location(0, Duel::Query::MONSTERS).compact.pluck(:code)
      assert_equal [ 5, 5 ], [ Duel::Query::BANISHED, Duel::Query::GRAVE ].map { |place| duel.query_location(0, place).compact.pluck(:code).intersection(DRAGONS).size }
    end
  end

  it "desiste de procurar depois de 20 mil tentativas" do
    run_lua(<<~LUA)
      local tries = 0
      local never = function() tries = tries + 1 return false end
      local found = Auxiliary.SelectUnselectGroup(Duel.GetFieldGroup(0, LOCATION_DECK, 0), nil, 0, 8, 8, never, 0)
      assert(found == false and tries == 20000, tries)
    LUA
  end
end
