require "test_helper"

class Economy::ChallengeRecipesTest < ActiveSupport::TestCase
  TRIES = 8
  WATCHED = (Economy::BonusCalculator::CARD_NAMES + Economy::Challenges::CARD_NAMES).uniq.index_by { |name| GoalPuzzle.code(name) }.freeze

  def completed(recipe, luck)
    puzzle = GoalPuzzle.new(recipe, luck:)
    stats = puzzle.play
    facts = Economy::Challenges::Facts.new(won: true, draw: false, turns: 99, opponent_turn: false, win_reason: puzzle.win&.fetch(:reason), counts: stats,
                                           summoned: WATCHED.values_at(*stats["summoned"]), used: WATCHED.values_at(*stats["used"]), finisher: WATCHED[stats["finisher"]],
                                           main: [], extra: [], restricted: [])
    Economy::Challenges.completed(facts)
  end

  ChallengeRecipes::ALL.each do |number, recipe|
    it "desafio #{number}, #{Economy::Challenges.label(number)}: dá para cumprir na engine" do
      assert (1..TRIES).any? { |luck| completed(recipe, luck).include?(number) }
    end
  end
end
