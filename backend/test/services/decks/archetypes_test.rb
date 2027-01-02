require "test_helper"

class Decks::ArchetypesTest < ActiveSupport::TestCase
  def extra_deck?(name) = PoolCards.pool.fetch(name)["tipos"].to_a.intersect?(Decks::Validator::EXTRA_DECK_TYPES)

  it "toda carta central existe no jogo, sai do Main Deck e aparece uma vez em cada arquétipo" do
    centers = Decks::Archetypes.all.map { |archetype| archetype["centrais"] }

    assert_empty centers.flatten - PoolCards.pool.keys
    assert_empty(centers.flatten.select { |name| extra_deck?(name) })
    assert(centers.all? { |names| names.any? && names == names.uniq })
  end

  it "todo monstro do Extra Deck que um arquétipo usa existe no jogo, e a raça do arquétipo também" do
    extras = Decks::Archetypes.all.flat_map { |archetype| archetype["extra"].to_a }

    assert_empty extras - PoolCards.pool.keys
    assert(extras.any? && extras.all? { |name| extra_deck?(name) })
    assert_empty Decks::Archetypes.all.filter_map { |archetype| archetype["raca"] } - Decks::CardFilter::RACES
  end

  it "a carta sem família é do arquétipo da raça dela, e a que tem família não" do
    alone, in_family, spell = [ [ [], [ "Cyberse" ] ], [ [ 0x36 ], [ "Cyberse" ] ], [ [], [] ] ].map { |families, races| Decks::Archetypes.center([ "Digitron" ], families, [ "vrains" ], races:) }

    assert_empty [ "Balancer Lord", "Decode Talker" ] - alone.to_a
    assert_empty in_family & [ "Balancer Lord", "Decode Talker" ]
    assert_empty spell
    assert_includes Decks::Archetypes.center([ "Cynet Regression" ], [ 0x118 ], [ "vrains" ]), "Balancer Lord"
  end

  it "acha o arquétipo pela família da escolhida, ou pela própria carta quando ele não tem família" do
    assert_includes Decks::Archetypes.center([ "Blackwing - Bora the Spear" ], [ 0x33 ], []), "Black Whirlwind"
    assert_includes Decks::Archetypes.center([ "Pyramid Turtle" ], [], []), "Book of Life"
    assert_empty Decks::Archetypes.center([ "Archfiend Soldier" ], [], [])
  end

  it "o arquétipo de uma época só vale para quem tem carta dela" do
    closed, open = [ %w[gx], %w[gx vrains] ].map { |eras| Decks::Archetypes.center([ "Thunder Dragon" ], [ 0x11c ], eras) }

    assert_empty closed
    assert_includes open, "Gold Sarcophagus"
  end
end
