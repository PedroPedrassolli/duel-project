require "test_helper"

class Decks::ArchetypesTest < ActiveSupport::TestCase
  it "toda carta central existe no jogo, sai do Main Deck e aparece uma vez em cada arquétipo" do
    centers = Decks::Archetypes.all.map { |archetype| archetype["centrais"] }

    assert_empty centers.flatten - PoolCards.pool.keys
    assert_empty(centers.flatten.select { |name| PoolCards.pool.fetch(name)["tipos"].to_a.intersect?(Decks::Validator::EXTRA_DECK_TYPES) })
    assert(centers.all? { |names| names.any? && names == names.uniq })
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
