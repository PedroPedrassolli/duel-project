require "test_helper"

class Decks::GroupsTest < ActiveSupport::TestCase
  Collection = Data.define(:candidates, :leaders) do
    def copies(_traits) = 3
  end

  def traits(name, type: "Monster", race: name, attack: 1500, families: [])
    Decks::Traits.new(Card.new(name:, card_type: type, monster_types: [], race:, level: 4, attack:, era: "gx"), families)
  end

  def several(name, race: name, **) = Array.new(6) { |number| traits("#{name} #{number}", race:, **) }

  def groups(seeds, *others, ready: [ [ "Kuriboh" ] ])
    collection = Collection.new([ *seeds.keys, *others.flatten ], seeds.select { |seed, _copies| seed.monster? })
    Decks::Groups.new(seeds, collection, collection, Decks::ReadyDecks.new(ready)).best(4)
  end

  def names(group) = group.cards.map { |card| card.name[/\D+/].strip }.uniq

  it "a carta sem família segue os decks prontos que a usam e a raça dela" do
    ready = several("Pronto")
    found = groups({ traits("Sangan", race: "Fiend") => 3 }, ready, several("Demônio", race: "Fiend"), several("Estranho"), ready: [ [ "Sangan", *ready.map(&:name) ], several("Estranho").map(&:name) ])

    assert_equal [ [ "Demônio" ], [ "Pronto" ] ], found.map { |group| names(group) }.sort
  end

  it "no deck começado, o grupo vale pelo quanto as cartas dele dizem" do
    ready = several("Pronto")
    seeds = { traits("Baby Dragon", race: "Dragon") => 1, traits("Time Wizard", race: "Spellcaster") => 3 }
    found = groups(seeds, ready, several("Mago", race: "Spellcaster"), several("Dragão", race: "Dragon"), ready: [ [ "Baby Dragon", "Time Wizard", *ready.map(&:name) ] ])

    assert_equal({ "Pronto" => 1, "Mago" => 0.75, "Dragão" => 0.25 }, found.to_h { |group| [ names(group).sole, group.closeness ] })
  end

  it "a magia que não aponta para ninguém pode seguir qualquer família ou raça, das mais fortes" do
    found = groups({ traits("Dark Hole", type: "Spell", race: nil) => 1 }, several("Fraco", attack: 500), several("Forte", attack: 1900, families: [ 7 ]))

    assert_equal [ "Forte" ], names(found.first)
  end

  it "grupo pequeno demais não dá um deck" do
    assert_empty groups({ traits("Sangan", race: "Fiend") => 3 }, several("Demônio", race: "Fiend").first(3))
  end
end
