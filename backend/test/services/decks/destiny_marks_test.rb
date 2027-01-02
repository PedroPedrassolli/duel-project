require "test_helper"

class Decks::DestinyMarksTest < ActiveSupport::TestCase
  Plan = Data.define(:names) do
    def ours?(traits) = names.include?(traits.name)
  end
  Scores = Data.define(:points) do
    def of(traits) = points.fetch(traits.name, 0)
  end

  def traits(name, type: "Monster", level: 4, **card) = Decks::Traits.new(Card.new(name:, card_type: type, monster_types: [], level:, **card), [])
  def spell(name) = traits(name, type: "Spell", level: nil)
  def marks(deck, ours: [], points: {}) = Decks::DestinyMarks.new(deck, Plan.new(ours), Scores.new(points)).cards.map(&:name)

  let(:monsters) { [ "Fraco", "Da família", "Forte" ].map { |name| traits(name) } }
  let(:points) { { "Forte" => 5, "Da família" => 2, "Gigante" => 9 } }

  it "marca as duas melhores cartas que salvam qualquer deck e a mais forte da família" do
    deck = [ *monsters, spell("Mirror Force"), spell("Dark Hole"), spell("Enemy Controller"), spell("Magia comum") ]

    assert_equal [ "Dark Hole", "Mirror Force", "Da família" ], marks(deck, ours: [ "Da família" ], points:).sort_by { |name| [ "Da família" == name ? 1 : 0, name ] }
  end

  it "sem carta que salve, marca três do deck, a da família primeiro" do
    assert_equal [ "Da família", "Forte", "Fraco" ], marks(monsters, ours: [ "Da família" ], points:)
  end

  it "não marca o monstro que não entra em campo sozinho na hora do aperto" do
    giant = traits("Gigante", level: 8, attack: 3000)
    boss = traits("Chefe", text: "Cannot be Normal Summoned/Set. Must be Special Summoned by its own effect.")

    assert_equal [ "Forte", "Da família", "Fraco" ], marks([ giant, boss, *monsters ], points:)
  end
end
