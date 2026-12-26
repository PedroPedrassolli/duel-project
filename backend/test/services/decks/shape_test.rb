require "test_helper"

class Decks::ShapeTest < ActiveSupport::TestCase
  Family = Data.define(:names) do
    def ours?(traits) = names.include?(traits.name)
    def asked?(traits) = traits.name == "Pedido"
  end

  def traits(name, type: "Monster", level: 4) = Decks::Traits.new(Card.new(name:, card_type: type, monster_types: %w[Effect], attack: 1500, level:), [])

  let(:monster) { traits("Monstro") }
  let(:big) { traits("Grande", level: 6) }
  let(:trap) { traits("Armadilha", type: "Trap") }

  def shape(cards, family = []) = Decks::Shape.new(Family.new(family)).tap { |shape| cards.each { |traits, copies| shape.add(traits, copies) } }

  it "monstro ajuda o deck até o tanto de sempre, e depois atrapalha cada vez mais" do
    few, enough, many = [ 10, 20, 28 ].map { |copies| shape({ monster => copies }).gain(monster) }

    assert_operator few, :>, 0
    assert_operator enough, :<, 0
    assert_operator many, :<, enough
  end

  it "cada armadilha e cada monstro que pede tributo a mais custa mais do que a anterior" do
    [ trap, big ].each do |traits|
      first, tenth = [ 0, 9 ].map { |copies| shape({ monster => 20, traits => copies }).gain(traits) }

      assert_operator tenth, :<, first
    end
  end

  it "monstro e magia do arquétipo ajudam mais do que os de fora, cada um menos do que o anterior" do
    [ monster, traits("Magia", type: "Spell") ].each do |traits|
      first, fourth = [ 0, 4 ].map { |copies| shape({ traits => copies }, [ traits.name ]).gain(traits) - shape({ traits => copies }).gain(traits) }

      assert_operator first, :>, fourth
      assert_operator fourth, :>, 0
    end
  end

  it "passar do tanto ideal de cartas do arquétipo não custa nada" do
    spell = traits("Magia", type: "Spell")

    assert_equal 0, shape({ spell => 9 }, [ spell.name ]).gain(spell)
  end

  it "o monstro que uma carta do deck pede ajuda só até ter o bastante" do
    asked = traits("Pedido")
    few, enough = [ 0, 12 ].map { |copies| shape({ asked => copies }).gain(asked) - shape({ monster => copies }).gain(monster) }

    assert_operator few, :>, 2
    assert_equal 0, enough
  end

  it "a magia de fora não muda a forma, e o ganho é o quanto o total muda" do
    before, after = [ 12, 13 ].map { |copies| shape({ monster => copies }).chance }

    assert_equal 0, shape({ monster => 12 }).gain(traits("Magia", type: "Spell"))
    assert_in_delta after - before, shape({ monster => 12 }).gain(monster)
  end
end
