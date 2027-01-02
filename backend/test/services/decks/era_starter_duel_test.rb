require "test_helper"

class Decks::EraStarterDuelTest < ActiveSupport::TestCase
  HAND, FIELD, GRAVE, EXTRA = Duel::Query::HAND, Duel::Query::MONSTERS, Duel::Query::GRAVE, Duel::Query::EXTRA
  UP, DOWN = DuelPuzzle::FACE_UP_ATTACK, DuelPuzzle::FACE_DOWN_DEFENSE
  FIRST_CHOICE = { select_position: { position: 1 }, select_effectyn: { yes: true }, select_yesno: { yes: true }, select_chain: { index: 0 } }.freeze

  before { Duel::Engine.any_instance.expects(:record_error).never }

  def code(name) = PoolCards.pool.fetch(name)["passcode"]

  def table(era, places, **rule)
    starter = Decks::EraStarter.find(era)
    cards = places.flat_map { |location, names| names.each_with_index.map { |name, index| [ name, location, index ] } }
    assert_empty cards.map(&:first) - starter.main.keys - starter.extra.keys
    @duel = DuelPuzzle.new(cards.map { |name, location, index| [ 0, code(name), location, location == FIELD ? index : 0, location == FIELD ? UP : DOWN ] }, **rule).start
    @prompt = @duel.next_prompt
  end

  def act(command, list, name, pick: [])
    index = @prompt[list].index { |card| name.nil? || card[:code] == code(name) }
    @duel.choose(@prompt, command:, index:)
    wanted = pick.map { |card| code(card) }
    @duel.choose(@prompt, answer(wanted)) while (@prompt = @duel.next_prompt)[:type] != :select_idlecmd
  end

  def answer(wanted)
    return FIRST_CHOICE.fetch(@prompt[:type]) unless %i[select_card select_tribute select_unselect_card].include?(@prompt[:type])

    cards = @prompt[:cards] || @prompt[:selectable]
    index = cards.index { |card| wanted.include?(card[:code]) }
    wanted.delete(cards[index][:code]) if index
    @prompt[:type] == :select_unselect_card ? { index: index || (@prompt[:finishable] ? -1 : 0) } : { indexes: [ index || 0 ] }
  end

  def monsters = @duel.query_location(0, FIELD).compact.pluck(:code)

  it "DM: um monstro do campo vira tributo de um maior" do
    table("dm", { FIELD => [ "Gemini Elf" ], HAND => [ "Summoned Skull" ] })
    act("summon", :summonable, "Summoned Skull")

    assert_equal [ code("Summoned Skull") ], monsters
  end

  it "GX: a Polimerização junta dois heróis da mão no Homem-Alado das Chamas" do
    table("gx", { HAND => [ "Elemental HERO Avian", "Elemental HERO Burstinatrix", "Polymerization" ], EXTRA => [ "Elemental HERO Flame Wingman" ] })
    act("activate", :activatable, "Polymerization")

    assert_equal [ code("Elemental HERO Flame Wingman") ], monsters
  end

  it "5D's: o Sucata Sincron traz o Guerreiro Veloz do Cemitério, e os dois viram o Guerreiro Sucata" do
    table("5ds", { HAND => [ "Junk Synchron" ], GRAVE => [ "Speed Warrior" ], EXTRA => [ "Junk Warrior" ] })
    act("summon", :summonable, "Junk Synchron")
    assert_equal [ code("Junk Synchron"), code("Speed Warrior") ].sort, monsters.sort

    act("spsummon", :spsummonable, "Junk Warrior")
    assert_equal [ code("Junk Warrior") ], monsters
  end

  it "ZEXAL: o Goblindbergh põe o Golem Gogogo em campo, e os dois viram a Utopia" do
    table("zexal", { HAND => [ "Goblindbergh", "Gogogo Golem" ], EXTRA => [ "Number 39: Utopia" ] })
    act("summon", :summonable, "Goblindbergh", pick: [ "Gogogo Golem" ])
    act("spsummon", :spsummonable, "Number 39: Utopia")

    assert_equal [ code("Number 39: Utopia") ], monsters
  end

  it "Arc-V: com os dois Magos nas Zonas de Pêndulo, os monstros da mão descem juntos" do
    hand = [ "Odd-Eyes Pendulum Dragon", "Performapal Silver Claw", "Performapal Drummerilla" ]
    table("arcv", { HAND => [ "Stargazer Magician", "Timegazer Magician", *hand ] }, pendulum: true)
    [ "Stargazer Magician", "Timegazer Magician" ].each { |mage| act("activate", :activatable, mage) }
    act("spsummon", :spsummonable, nil, pick: hand)

    assert_equal hand.map { |name| code(name) }.sort, monsters.sort
  end

  it "VRAINS: dois Cibersos viram um Link 2, e ele com mais um vira o Decodificar Transmissor" do
    table("vrains", { HAND => [ "Cyberse Wizard", "Backup Secretary" ], FIELD => [ "Leotron" ], EXTRA => [ "Honeybot", "Decode Talker" ] }, links: true)
    act("summon", :summonable, "Cyberse Wizard")
    act("spsummon", :spsummonable, "Honeybot", pick: [ "Leotron", "Cyberse Wizard" ])
    assert_equal [ code("Honeybot") ], monsters

    act("spsummon", :spsummonable, "Backup Secretary")
    act("spsummon", :spsummonable, "Decode Talker", pick: [ "Honeybot", "Backup Secretary" ])
    assert_equal [ code("Decode Talker") ], monsters
  end
end
