require "test_helper"

class Characters::VrainsDuelTest < ActiveSupport::TestCase
  LADDER = %w[hanoi akira_zaizen brave_battler].freeze
  SLOW = %w[akira_zaizen ghost_gal specter].freeze
  SEEDS = 1..16
  FLOOR = 0.25

  def rival(id) = Characters::Roster.find(id)
  def starter = Decks::EraStarter.find("vrains")

  def duel(seed, one, other)
    RivalDuel.new(seed, decks: [ one, other ].map { |owner| RivalDuel.deck(owner.try(:deck) || owner) }, skills: [ one, other ].map { |owner| owner.try(:skill) || 1 }).play
  end

  it "o deck inicial vence os três primeiros rivais acima do piso" do
    wins = LADDER.index_with { |id| SEEDS.count { |seed| duel(seed, starter, rival(id)).winner.zero? }.fdiv(SEEDS.size) }

    assert_empty wins.select { |_id, share| share < FLOOR }
  end

  it "todo duelo acaba, também entre os decks de campo, virada e armadilha" do
    pairs = SLOW.combination(2).to_a + Characters::Roster.trail("vrains").map(&:id).each_cons(2).to_a
    results = pairs.index_with { |ids| duel(ids.join.sum, *ids.map { |id| rival(id) }) }

    assert_empty results.reject { |_ids, result| result.winner }.keys
  end
end
