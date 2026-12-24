require "test_helper"

class Decks::ThemeTest < ActiveSupport::TestCase
  Shelf = Data.define(:cards) do
    def playable = cards.keys
    def copies(traits) = cards.fetch(traits)
  end

  def traits(name, families: [], era: "gx", attack: 1500, race: "Warrior")
    Decks::Traits.new(Card.new(name:, card_type: "Monster", monster_types: %w[Normal], card_attribute: "EARTH", race:, level: 4, attack:, era:), families)
  end

  def group(name, size, **) = Array.new(size) { |number| traits("#{name} #{number}", **) }
  def theme(seed, *others, copies: 3, ready: []) = Decks::Theme.new([ seed ], Shelf.new([ seed, *others ].index_with(copies)), Decks::ReadyDecks.new(ready.presence || [ [ "Kuriboh" ] ]))

  let(:machina) { 0x36 }

  it "com cartas bastantes da família, o tema é só ela" do
    family, strangers = group("Machina", 6, families: [ machina ], race: "Machine"), group("Estranho", 6, attack: 1900)
    theme = theme(traits("Machina Peacekeeper", families: [ machina ], race: "Machine"), *family, *strangers)

    assert_equal([ true, false ], [ family, strangers ].map { |cards| cards.all? { |traits| theme.own?(traits) } })
    assert_empty theme.core & strangers
  end

  it "com poucas, junta o grupo mais forte que combina com ela" do
    family, strangers = group("Machina", 2, families: [ machina ], race: "Machine"), group("Estranho", 6, attack: 1900)
    theme = theme(traits("Machina Peacekeeper", families: [ machina ], race: "Machine"), *family, *strangers)

    assert(strangers.all? { |traits| theme.own?(traits) })
    assert_empty family - theme.core
  end

  it "sem família, segue um deck pronto que usa a carta" do
    ready = group("Pronto", 6, race: "Fiend")
    theme = theme(traits("Sangan", race: "Fiend"), *ready, *group("Estranho", 6, attack: 1900), ready: [ [ "Sangan", *ready.map(&:name) ], [ "Kuriboh" ] ])

    assert(ready.all? { |traits| theme.own?(traits) })
  end

  it "a família são as cartas ligadas à escolhida, e só com bastante monstro ela dá um deck" do
    seed, family, stranger = traits("Machina Peacekeeper", families: [ machina ]), group("Machina", 3, families: [ machina ]), traits("Estranho")
    small, whole = [ 2, 3 ].map { |copies| theme(seed, *family, stranger, copies:) }

    assert_equal([ true, true, false ], [ seed, family.first, stranger ].map { |traits| whole.family?(traits) })
    assert_equal [ false, true ], [ small.family_deck?, whole.family_deck? ]
    refute theme(Decks::Traits.new(Card.new(name: "Machina Armored Unit", card_type: "Spell", monster_types: [], era: "gx"), [ machina ]), *family).family_deck?
  end

  it "não sugere carta de era mais nova sem ligação com a escolhida" do
    newer = [ traits("Parente", families: [ machina ], era: "arcv"), traits("Outra", era: "arcv") ]
    theme = theme(traits("Escolhida", families: [ machina ]), *newer)

    assert_equal [ "Parente" ], theme.candidates.map(&:name)
  end
end
