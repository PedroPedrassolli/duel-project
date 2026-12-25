require "test_helper"

class Decks::ThemeTest < ActiveSupport::TestCase
  MACHINA = 0x36
  CRYSTAL = 0x34

  Shelf = Data.define(:cards) do
    def playable = cards.keys
    def copies(traits) = cards.fetch(traits)
  end

  def traits(name, families: [], type: "Monster", era: "gx", race: name, attack: 1500, **card)
    Decks::Traits.new(Card.new(name:, card_type: type, monster_types: [], card_attribute: "EARTH", race:, level: 4, attack:, era:, **card), families)
  end

  def group(name, size, **) = Array.new(size) { |number| traits("#{name} #{number}", **) }
  def shelf(*cards) = Shelf.new(cards.flatten.index_with(3))
  def theme(seeds, *others) = Decks::Theme.new(seeds, shelf(seeds.keys, others))
  def options(seeds, *others, ready: [ [ "Kuriboh" ] ]) = Decks::Theme.options(seeds, shelf(seeds.keys, others), Decks::ReadyDecks.new(ready))

  let(:machina) { group("Machina", 6, families: [ MACHINA ]) }
  let(:crystal) { group("Fera", 6, families: [ CRYSTAL ]) }
  let(:strangers) { group("Estranho", 6, attack: 1900) }

  it "a família da escolhida é o plano, e quem não tem ligação com ela fica de fora" do
    theme = theme({ traits("Escolhida", families: [ MACHINA ]) => 3 }, machina, strangers)

    assert_equal [ [ 1 ], [ 0 ] ], [ machina, strangers ].map { |cards| cards.map { |card| theme.follows(card) }.uniq }
    assert theme.enough?
  end

  it "a carta citada pelo nome segue mais que a família, e a parente, a que ele pede e a da mesma raça seguem menos" do
    seed = traits("Escolhida", families: [ 0x1036 ], race: "Machine", text: "Destroy 1 \"Alvo\". Special Summon 1 Dragon monster from your hand.")
    cited, cousin, asked, helper, same_race = traits("Alvo"), traits("Parente", families: [ 0x2036 ]), traits("Dragão", race: "Dragon"),
                                              traits("Apoio", type: "Spell", race: nil, text: "All Machine monsters gain 500 ATK."), traits("Robô", race: "Machine")
    theme = theme({ seed => 3 }, cited, cousin, asked, helper, same_race)

    assert_equal [ 1.5, 0.7, 0.7, 0.4, 0.15 ], [ cited, cousin, asked, helper, same_race ].map { |card| theme.follows(card).round(2) }
  end

  it "no deck começado, o plano é o da maioria das cartas" do
    seeds = { **machina.first(3).index_with(3), crystal.first => 1, traits("Magia", type: "Spell", race: nil) => 3 }
    theme = theme(seeds, machina.drop(3), crystal.drop(1))

    assert_in_delta 1, theme.follows(machina.last)
    assert_operator theme.follows(crystal.last), :<, 0.2
    assert_equal [ true, false ], [ machina.last, crystal.last ].map { |card| theme.heart?(card) }
  end

  it "com poucas cartas ligadas, junta um grupo que combina com ela" do
    seed = traits("Escolhida", families: [ MACHINA ], race: "Fiend")
    fiends = group("Demônio", 6, race: "Fiend")
    theme = options({ seed => 3 }, machina.first(2), fiends, strangers).sole

    refute theme.enough?
    assert_equal [ 1, 0.3, 0 ], [ machina.first, fiends.first, strangers.first ].map { |card| theme.follows(card) }
  end

  it "com cartas bastantes, não junta grupo nenhum" do
    assert_equal 1, options({ traits("Escolhida", families: [ MACHINA ], race: "Fiend") => 3 }, machina, group("Demônio", 6, race: "Fiend")).size
  end

  it "carta de qualquer era pode entrar" do
    assert_equal %w[Escolhida Nova], theme({ traits("Escolhida") => 3 }, traits("Nova", era: "arcv")).candidates.map(&:name)
  end

  it "a escolhida faz parte do próprio plano, e o material que vai com ela numa Fusão também" do
    neos, dolphin, avian = [ "Neos", "Dolphin", "Avian" ].map { |name| traits(name) }
    fusion = Decks::Traits.new(Card.new(name: "Aqua Neos", card_type: "Monster", monster_types: %w[Fusion], era: "gx", text: "\"Neos\" + \"Dolphin\""), [])
    theme = theme({ neos => 1 }, dolphin, avian, fusion)

    assert_equal [ 1.5, 1, 0 ], [ neos, dolphin, avian ].map { |card| theme.follows(card) }
  end
end
