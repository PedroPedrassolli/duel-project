require "test_helper"

class Matches::LinkMatchTest < ActiveSupport::TestCase
  GEMINI_ELF = 69_140_098
  LINK_SPIDER = 98_978_921
  EXTRA = Duel::Query::EXTRA
  MZONE = Duel::Query::MONSTERS

  def deck(*extra) = { main: [ GEMINI_ELF ] * 40, extra: }

  def start(first, second = deck)
    match = Match.create!(mode: "1x1", banlist: true, destiny_draw: false, seed: [ 1, 2, 3, 4 ], started_at: Time.current)
    [ first, second ].each_with_index { |deck, team| match.players.create!(team:, seat: team, deck:) }
    match.start!
    match.reload
  end

  def respond(match, choice)
    Matches::Game.new(match).respond!(match.prompt_team, choice)
    match.reload
  end

  def summon_spider(match)
    respond(match, command: "summon", index: 0)
    respond(match, command: "spsummon", index: 0)
    respond(match, index: 0)
  end

  def table(match, team = 0) = Matches::Game.new(match).view(team)

  it "a regra do Link fica gravada na partida quando um dos decks tem Link, e só então a mesa muda" do
    linked = start(deck, deck(LINK_SPIDER))
    plain = start(deck)

    assert_equal [ true, false ], [ linked.links, plain.links ]
    assert_equal [ [ true, 7 ], [ nil, 5 ] ], [ linked, plain ].map { |match| table(match).then { |view| [ view[:links], view[:sides][0][:monsters].size ] } }
  end

  it "o jogador escolhe a zona do Link, com a sugestão, e a partida conta a Invocação-Link" do
    match = summon_spider(start(deck(LINK_SPIDER)))
    assert_equal [ "select_place", LINK_SPIDER, [ 0, MZONE, 5 ] ], match.prompt.values_at("type", "placing", "suggested")

    respond(match, places: [ 0, MZONE, 6 ])
    side = table(match)[:sides][0]
    assert_equal LINK_SPIDER, side[:monsters][6][:code]
    assert_equal [ 1, 1 ], match.stats["teams"][0].values_at("link_summons", "max_turn_links")
    assert_nil table(match, 1)[:sides][0][:extra_cards]
  end

  it "o replay refaz o duelo com a mesma regra e as mesmas zonas" do
    match = respond(summon_spider(start(deck(LINK_SPIDER))), places: [ 0, MZONE, 6 ])
    Matches::Game.new(match).surrender!(1)
    frame = Matches::Replay.new(match.reload).frames(0, 1).last[:view]

    assert_equal [ true, LINK_SPIDER ], [ frame[:links], frame[:sides][0][:monsters][6][:code] ]
    match.update!(links: false)
    assert_raises(Duel::Session::InvalidResponse, Duel::ResponseEncoder::InvalidChoice) { Matches::Replay.new(match.reload).frames(0, 1) }
  end

  it "a partida que começou antes da coluna existir segue na regra de sempre, mesmo refeita do zero" do
    match = start(deck)
    respond(match, command: "summon", index: 0)
    before = table(match)
    Duel::Session::CACHE.clear
    match.update!(stats: match.stats.merge("state" => match.stats["state"].except("turn_links")))

    assert_equal before, table(match)
    assert_equal 2, respond(match, command: "end").turn
  end

  it "o tempo que acaba na pergunta da zona encerra a partida como qualquer outra" do
    match = summon_spider(start(deck(LINK_SPIDER)))

    assert Matches::Game.new(match).expire!(match.deadline_at + 1)
    assert_equal [ "timeout", 1 ], match.reload.values_at(:finish_reason, :winner_team)
  end
end
