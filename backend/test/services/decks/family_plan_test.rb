require "test_helper"

class Decks::FamilyPlanTest < ActiveSupport::TestCase
  TROUPE = 0x9f

  def traits(name, *codes) = Decks::Traits.new(Card.new(name:, card_type: "Monster", monster_types: %w[Effect], level: 4), codes)

  it "a chance de ver a família cresce com as cópias dela, e só com elas" do
    plan = Decks::FamilyPlan.new(TROUPE)
    actor, stranger = traits("Ator", TROUPE), traits("Estranho", 0x36)
    plan.add(stranger, 3)
    before = plan.chance
    plan.add(actor, 3)

    assert_equal 0, before
    assert_operator plan.chance, :>, 0
    assert_operator plan.gain(actor), :>, 0
    assert_equal 0, plan.gain(stranger)
  end

  it "a família que já tem muitas cartas ganha menos com mais uma" do
    few, many = [ 3, 12 ].map { |copies| Decks::FamilyPlan.new(TROUPE).tap { |plan| plan.add(traits("Ator", TROUPE), copies) } }

    assert_operator few.gain(traits("Atriz", TROUPE)), :>, many.gain(traits("Atriz", TROUPE))
  end
end
