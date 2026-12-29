require "test_helper"

class Economy::EraChallengesTest < ActiveSupport::TestCase
  LIST = Economy::EraChallenges::LIST

  def card(era, type: "Monster", kinds: [ "Effect" ], race: "Dragon") = Card.new(card_type: type, era:, monster_types: kinds, race:)

  def done(counts: {}, main: [ card("gx") ] * 40, extra: [ card("gx") ], character: "yugi", turns: 11, won: true, summoned: [])
    era_win = Economy::EraWin.new(eras: (main + extra).map(&:era).tally, rival: character, turns:)
    duel = Economy::Challenges::Facts.new(won:, counts:, main:, extra:, era_win:, turns:, summoned:)
    Economy::Challenges.completed(duel, LIST)
  end

  it "são 26, numerados depois dos do jogo, e o nome sai pelo número" do
    assert_equal (201..226).to_a, LIST.pluck(:number)
    assert_equal 26, LIST.pluck(:label).uniq.size
    assert_equal "Vencer Leo Akaba", Economy::Challenges.label(212)
    assert_empty done
  end

  it "conta o que saiu do Extra Deck, mesmo perdendo, menos o de fazer as três Invocações" do
    assert_equal [ 201 ], done(counts: { "synchro_summons" => 4 }, won: false)
    assert_equal [ 202, 203 ], done(counts: { "xyz_summons" => 4, "extra_summons" => 8 })
    all = { "fusion_summons" => 1, "synchro_summons" => 1, "xyz_summons" => 1 }
    assert_equal [ 204 ], done(counts: all)
    assert_empty done(counts: all, won: false)
    assert_empty done(counts: all.except("fusion_summons"))
  end

  it "as cartas de cada época contam na vitória, e a dupla pede as duas no mesmo duelo" do
    { "Stardust Dragon" => 213, "Shooting Star Dragon" => 214, "Earthbound Immortal Uru" => 216, "Number 39: Utopia" => 218,
      "Number C39: Utopia Ray" => 219, "Galaxy-Eyes Photon Dragon" => 221, "Odd-Eyes Pendulum Dragon" => 222 }.each do |name, number|
      assert_equal [ [ number ], [] ], [ done(summoned: [ name ]), done(summoned: [ name ], won: false) ]
    end
    assert_equal [ 213, 215 ], done(summoned: [ "Stardust Dragon", "Red Dragon Archfiend" ])
    assert_equal [ 224 ], done(summoned: [ "Dark Rebellion Xyz Dragon", "Clear Wing Synchro Dragon" ])
    assert_empty done(summoned: [ "Dark Rebellion Xyz Dragon" ])
    assert_equal [ 220 ], done(summoned: [ "Number 17: Leviathan Dragon", "Number 32: Shark Drake", "Number 50: Blackship of Corn" ])
    assert_empty done(summoned: [ "Number 17: Leviathan Dragon", "Number 32: Shark Drake", "Rose, Warrior of Revenge" ])
  end

  it "6 monstros com Invocação-Pêndulo, os tipos que o jogo de referência não tinha e o deck só do DM contra o GX" do
    assert_equal [ [ 223 ], [] ], [ 6, 5 ].map { |count| done(counts: { "pendulum_summons" => count }, won: false) }
    assert_equal [ [ 217 ], [ 225 ] ], %w[Psychic Wyrm].map { |race| done(main: [ card("arcv", race:), card("arcv", type: "Trap", race: nil) ]) }
    assert_empty done(main: [ card("arcv", race: "Wyrm"), card("arcv") ])
    assert_equal [ 226 ], done(character: "chumley", main: [ card("dm") ], extra: [ card("dm") ])
    assert_empty done(character: "chumley")
  end

  it "deck velho contra cada época, sem Extra, só de Pêndulo e os rivais certos" do
    pendulum = card("arcv", kinds: %w[Pendulum Effect])

    assert_equal [ [ 205 ], [ 206 ], [ 207 ] ], %w[trudge bronk yuya].map { |character| done(character:) }
    assert_empty done(character: "yuya", main: [ card("5ds") ])
    assert_equal [ 207, 210 ], done(character: "yuya", extra: [])
    assert_equal [ 208, 211 ], done(main: [ pendulum ], turns: 10)
    assert_equal [ 211 ], done(main: [ pendulum, card("arcv", type: "Spell", kinds: []) ], turns: 11)
    assert_empty done(main: [ pendulum, card("arcv") ], turns: 11)
    assert_equal [ 212 ], done(character: "leo_akaba", main: [ card("arcv") ])
    assert_empty done(main: [ card("gx", type: "Spell") ])
    assert_equal [ 209 ], done(main: Card::ERAS.flat_map { |era| [ card(era) ] * 10 })
    assert_equal [ 209 ], done(main: { "dm" => 6, "gx" => 4, "5ds" => 10, "zexal" => 10, "arcv" => 10 }.flat_map { |era, count| [ card(era) ] * count }, extra: [])
  end
end
