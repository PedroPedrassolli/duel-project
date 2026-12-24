require "test_helper"

class Decks::StrongThemesTest < ActiveSupport::TestCase
  it "cada tema forte é uma família da engine com monstros bastantes para um deck" do
    families = Hash.new(0)
    PoolCards.pool.each_value do |card|
      next unless card["tipo"] == "Monster"

      Duel::Engine.cards.find(PoolCards.row(card)[:engine_code])&.setcodes.to_a.map { |code| code & Decks::Traits::FAMILY }.uniq.each { |family| families[family] += 1 }
    end

    assert_operator Decks::StrongThemes.families.size, :>=, 20
    assert_empty(Decks::StrongThemes.families.select { |family| families[family] < 5 })
  end
end
