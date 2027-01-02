require "test_helper"

class Economy::EraChallengesTest < ActiveSupport::TestCase
  include OpenVrains

  LIST = Economy::EraChallenges::LIST

  before { open_vrains }

  def card(era, type: "Monster", kinds: [ "Effect" ], race: "Dragon") = Card.new(card_type: type, era:, monster_types: kinds, race:)

  def done(counts: {}, main: [ card("gx") ] * 40, extra: [ card("gx") ], character: "yugi", turns: 11, won: true, summoned: [])
    era_win = Economy::EraWin.new(eras: (main + extra).map(&:era).tally, rival: character, turns:)
    duel = Economy::Challenges::Facts.new(won:, counts:, main:, extra:, era_win:, turns:, summoned:)
    Economy::Challenges.completed(duel, Economy::Challenges.shown_to(nil, LIST))
  end

  it "são 36, numerados depois dos do jogo, e o nome sai pelo número" do
    assert_equal (201..236).to_a, LIST.pluck(:number)
    assert_equal 36, LIST.pluck(:label).uniq.size
    assert_equal "Vencer Leo Akaba", Economy::Challenges.label(212)
    assert_equal "Vencer Playmaker", Economy::Challenges.label(236)
    assert_empty done
  end

  it "com o VRAINS fechado são os 26 de hoje: nenhum de Link, e o de cada época pede 10 cartas de cinco épocas" do
    Current.game_settings = GameSettings::DEFAULTS
    five = Card::ERAS.without("vrains")

    assert_equal (201..226).to_a, Economy::Challenges.shown_to(nil, LIST).pluck(:number)
    assert_equal "Vencer com 10 cartas de cada época no deck", Economy::Challenges.label(209)
    assert_equal [ [ 209 ], [] ], [ 10, 9 ].map { |count| done(main: five.flat_map { |era| [ card(era) ] * count }, extra: []) }
    assert_empty done(counts: { "link_summons" => 5, "biggest_link" => 4 }, summoned: [ "Decode Talker" ], character: "playmaker", main: [ card("vrains") ])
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

  it "os de Link contam mesmo perdendo, menos o de Link 4, e a mesa cheia de setas" do
    assert_equal [ [ 227 ], [] ], [ 5, 4 ].map { |count| done(counts: { "link_summons" => count }, won: false) }
    assert_equal [ [ 228 ], [] ], [ 3, 2 ].map { |count| done(counts: { "max_turn_links" => count }, won: false) }
    assert_equal [ [ 229 ], [] ], [ 2, 1 ].map { |count| done(counts: { "max_pointed_monsters" => count }, won: false) }
    assert_equal [ [ 230 ], [ 230 ], [] ], [ 5, 4, 3 ].map { |rating| done(counts: { "biggest_link" => rating }) }
    assert_empty done(counts: { "biggest_link" => 4 }, won: false)
  end

  it "as cartas do VRAINS: os Transmissores contam por nome, com o Transmissor escrito junto ou separado" do
    assert_equal [ [ 231 ], [ 232 ] ], [ [ "Decode Talker" ], [ "Borreload Dragon" ] ].map { |names| done(summoned: names) }
    assert_equal [ 233 ], done(summoned: [ "Encode Talker", "Accesscode Talker", "Code Talker Inverted" ])
    assert_empty done(summoned: [ "Encode Talker", "Accesscode Talker", "Firewall Dragon" ])
    assert_equal [ 234 ], done(main: [ card("vrains", race: "Cyberse"), card("vrains", type: "Trap", race: nil) ])
    assert_equal [ 236 ], done(character: "playmaker", main: [ card("vrains") ])
  end

  it "deck velho contra cada época, sem Extra, só de Pêndulo e os rivais certos" do
    pendulum = card("arcv", kinds: %w[Pendulum Effect])

    assert_equal [ [ 205 ], [ 206 ], [ 207 ], [ 235 ] ], %w[trudge bronk yuya gore].map { |character| done(character:) }
    assert_empty done(character: "yuya", main: [ card("5ds") ])
    assert_equal [ 207, 210 ], done(character: "yuya", extra: [])
    assert_equal [ 208, 211 ], done(main: [ pendulum ], turns: 10)
    assert_equal [ 211 ], done(main: [ pendulum, card("arcv", type: "Spell", kinds: []) ], turns: 11)
    assert_empty done(main: [ pendulum, card("arcv") ], turns: 11)
    assert_equal [ 212 ], done(character: "leo_akaba", main: [ card("arcv") ])
    assert_empty done(main: [ card("gx", type: "Spell") ])
    assert_equal "Vencer com 8 cartas de cada época no deck", Economy::Challenges.label(209)
    assert_equal [ 209 ], done(main: Card::ERAS.flat_map { |era| [ card(era) ] * 8 })
    assert_empty done(main: Card::ERAS.without("vrains").flat_map { |era| [ card(era) ] * 8 })
    assert_equal [ 209 ], done(main: { "dm" => 5, "gx" => 3, "5ds" => 8, "zexal" => 8, "arcv" => 8, "vrains" => 8 }.flat_map { |era, count| [ card(era) ] * count }, extra: [])
  end
end
