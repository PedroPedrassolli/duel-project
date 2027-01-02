require "test_helper"

class Duel::SelfDestroyTest < ActiveSupport::TestCase
  SPIRIT_REAPER = 23_205_979
  MALEFIC_BLUE_EYES = 9_433_350
  UNIONS = { "Torque Tune Gear" => 79_538_761, "Buster Blaster" => 63_676_256, "Leng Ling" => 70_298_454 }.freeze
  TYPHOON = 5_318_639
  YAMI = 59_197_169
  MZONE = Duel::Query::MONSTERS
  SZONE = Duel::Query::SPELLS
  GRAVE = Duel::Query::GRAVE
  UP = DuelPuzzle::FACE_UP_ATTACK

  before { Duel::Engine.any_instance.expects(:record_error).never }

  def next_choice(duel)
    prompt = duel.next_prompt
    return prompt unless prompt[:type] == :select_chain

    duel.choose(prompt, index: -1)
    next_choice(duel)
  end

  def activate(duel, code, target:)
    idle = next_choice(duel)
    duel.choose(idle, command: "activate", index: idle[:activatable].index { |card| card[:code] == code })
    prompt = next_choice(duel)
    duel.choose(prompt, indexes: [ prompt[:cards].index { |card| card[:code] == target } ])
  end

  def table(duel)
    assert_equal :select_idlecmd, next_choice(duel)[:type]
    [ MZONE, SZONE, GRAVE ].map { |location| duel.query_location(0, location).compact.pluck(:code).sort }
  end

  UNIONS.each do |name, union|
    it "a #{name} equipada no Spirit Reaper é destruída no lugar dele, e o duelo segue" do
      duel = DuelPuzzle.new([ [ 0, SPIRIT_REAPER, MZONE, 0, UP ], [ 0, union, MZONE, 1, UP ] ]).start
      activate(duel, union, target: SPIRIT_REAPER)

      assert_equal [ [ SPIRIT_REAPER ], [], [ union ] ], table(duel)
    end
  end

  it "quem se destrói sem Campo leva a União primeiro e vai logo depois" do
    gear = UNIONS["Torque Tune Gear"]
    monsters = [ MALEFIC_BLUE_EYES, gear ].each_with_index.map { |code, zone| [ 0, code, MZONE, zone, UP ] }
    duel = DuelPuzzle.new([ *monsters, [ 0, YAMI, SZONE, 5, UP ], [ 0, TYPHOON, Duel::Query::HAND, 0, DuelPuzzle::FACE_DOWN_DEFENSE ] ]).start
    activate(duel, gear, target: MALEFIC_BLUE_EYES)
    activate(duel, TYPHOON, target: YAMI)

    assert_equal [ [], [], [ YAMI, TYPHOON, gear, MALEFIC_BLUE_EYES ].sort ], table(duel)
  end
end
