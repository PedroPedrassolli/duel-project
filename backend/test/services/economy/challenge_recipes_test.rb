require "test_helper"

class Economy::ChallengeRecipesTest < ActiveSupport::TestCase
  TRIES = 8
  NAMES = ChallengeRecipes::ALL.values.flat_map { |recipe| ChallengeRecipes.cards(recipe) }.uniq.index_by { |name| GoalPuzzle.code(name) }.freeze

  def done?(number, recipe, luck)
    puzzle = GoalPuzzle.new(recipe, luck:)
    stats = puzzle.play
    facts = Economy::Challenges::Facts.new(won: true, draw: false, turns: 99, opponent_turn: false, win_reason: puzzle.win&.fetch(:reason), counts: stats,
                                           summoned: NAMES.values_at(*stats["summoned"]).compact, used: NAMES.values_at(*stats["used"]).compact, finisher: NAMES[stats["finisher"]],
                                           main: [], extra: [], restricted: [])
    Economy::Challenges.completed(facts, Economy::Challenges.all.select { |challenge| challenge[:number] == number }).any?
  end

  ChallengeRecipes::ALL.each do |number, recipe|
    it "desafio #{number}, #{Economy::Challenges.label(number)}: dá para cumprir na engine" do
      assert (1..TRIES).any? { |luck| done?(number, recipe, luck) }
    end
  end
end
