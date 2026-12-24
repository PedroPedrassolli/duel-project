require "test_helper"

class Decks::CardFilterTest < ActiveSupport::TestCase
  def monster(name = "Monstro", race: "Warrior", card_attribute: "DARK", level: 4)
    Decks::Traits.new(Card.new(name:, card_type: "Monster", monster_types: %w[Effect], race:, card_attribute:, level:), [])
  end

  def accepts?(text, traits) = Decks::CardFilter.new(text).accepts?(traits)

  it "entende nome, raça, atributo e nível" do
    assert accepts?("1 \"Kozmo\" monster", monster("Kozmo Farmgirl"))
    refute accepts?("1 \"Kozmo\" monster", monster)
    assert_equal [ true, false ], [ "Warrior", "Dragon" ].map { |race| accepts?("1 Warrior monster", monster(race:)) }
    assert_equal [ true, false ], [ "DARK", "LIGHT" ].map { |card_attribute| accepts?("2 DARK monsters", monster(card_attribute:)) }
    assert_equal [ true, false ], [ 4, 5 ].map { |level| accepts?("2 Level 4 monsters", monster(level:)) }
  end

  it "o nível pode ter um limite" do
    assert_equal [ true, true, false ], [ 3, 4, 5 ].map { |level| accepts?("1 Level 4 or lower monster", monster(level:)) }
    assert_equal [ false, true, true ], [ 4, 5, 8 ].map { |level| accepts?("1 Level 5 or higher monster", monster(level:)) }
  end

  it "todas as condições valem juntas, e sem condição aceita qualquer carta" do
    refute accepts?("1 Level 4 or lower Dragon monster", monster)
    assert accepts?("1 monster", monster)
  end

  it "magia não passa quando o texto pede raça, atributo ou nível" do
    spell = Decks::Traits.new(Card.new(name: "Magia", card_type: "Spell", monster_types: []), [])

    refute accepts?("1 Warrior monster", spell)
    assert accepts?("\"Magia\"", spell)
  end
end
