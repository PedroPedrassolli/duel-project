require "test_helper"

class Characters::VrainsRosterTest < ActiveSupport::TestCase
  include PoolCards

  LINK = "Link"
  ORDER = %w[hanoi akira_zaizen brave_battler ghost_gal gore blue_angel ai blue_maiden specter soulburner varis playmaker].freeze
  LEVELS = ([ 1 ] * 3) + ([ 2 ] * 5) + [ 3, 2, 3, 3 ]
  READ_ANOTHER_WAY = {
    "Enraged Battle Ox" => "vale para Besta, Besta-Guerreira ou Besta Alada, e a leitura pede as três",
    "Salamangreat Almiraj" => "pede um monstro de Invocação-Normal, e a leitura entende monstro Normal"
  }.freeze

  let(:trail) { Characters::Roster.trail("vrains") }

  def traits(cards)
    add_cards(trail.flat_map { |character| character.deck.card_names }.uniq)
    @traits ||= Decks::Traits.of(Card.all.to_a).index_by(&:name)
    cards.to_h { |name, copies| [ @traits.fetch(name), copies ] }
  end

  def copies(cards, request, owner)
    cards.sum { |card, amount| request.met_by?(card) ? amount - (card == owner && !owner.purpose.calls_itself? ? 1 : 0) : 0 }
  end

  def made_with_extra?(card, main, others)
    card.parts.in?(main + others) && (!card.needs_fusion_spell? || main.any? { |spell| card.parts.fused_by?(spell) })
  end

  it "são 12, do Cavaleiro de Hanoi ao Playmaker, na ordem medida em duelos" do
    assert_equal ORDER, trail.map(&:id)
    assert_equal LEVELS, trail.map(&:skill)
    assert_equal %w[blue_angel specter varis], trail.reject(&:rehearses).map(&:id)
  end

  it "nenhum deck tem carta que não funciona nele" do
    idle = trail.to_h do |character|
      main = traits(character.deck.main)
      cards = main.merge(traits(character.deck.extra))
      [ character.id, main.keys.reject { |card| card.purpose.choices.any? { |requests| requests.all? { |request| copies(cards, request, card).positive? } } }.map(&:name) - READ_ANOTHER_WAY.keys ]
    end

    assert_empty idle.reject { |_id, names| names.empty? }
  end

  it "todo monstro do Extra Deck tem matéria possível no próprio deck" do
    stuck = trail.to_h do |character|
      main, extra = traits(character.deck.main), traits(character.deck.extra).keys
      picks = Decks::ExtraPicks.new(main)
      alone = extra.reject { |card| picks.possible?(card) || made_with_extra?(card, main.keys, extra - [ card ]) }
      [ character.id, alone.map(&:name) - READ_ANOTHER_WAY.keys ]
    end

    assert_empty stuck.reject { |_id, names| names.empty? }
  end

  it "todo deck faz Invocação-Link, e a carta-símbolo está nele e não é a de nenhum outro rival" do
    trail.each do |character|
      assert traits(character.deck.extra).keys.any? { |card| card.type?(LINK) }, character.id
      assert_includes character.deck.card_names, character.signature
    end
    assert_equal trail.map(&:signature), trail.map(&:signature) - (Characters::Roster.all - trail).map(&:signature)
    assert_equal trail.size, trail.map(&:signature).uniq.size
  end
end
