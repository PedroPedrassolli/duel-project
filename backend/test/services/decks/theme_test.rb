require "test_helper"

class Decks::ThemeTest < ActiveSupport::TestCase
  MACHINA = 0x36
  CRYSTAL = 0x34

  Shelf = Data.define(:cards) do
    def playable = cards.keys
    def copies(traits) = cards.fetch(traits)
  end

  def traits(name, families: [], type: "Monster", types: [], era: "gx", race: name, attack: 1500, **card)
    Decks::Traits.new(Card.new(name:, card_type: type, monster_types: types, card_attribute: "EARTH", race:, level: 4, attack:, era:, **card), families)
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

    assert_equal [ 1.5, 0.7, 0, 0.4, 0.15 ], [ cited, cousin, asked, helper, same_race ].map { |card| theme.follows(card).round(2) }
    assert_equal [ asked ], [ cited, cousin, asked, helper, same_race ].select { |card| theme.asked?(card) }
    assert_equal 0.7, theme.pull(asked)
  end

  it "a carta que cita pelo nome uma da família também é do plano" do
    support = traits("Apoio", text: "Special Summon 1 \"Machina 2\" from your hand.")
    theme = theme({ machina.first => 3 }, machina.drop(1), support, strangers)

    assert_equal [ true, false ], [ support, strangers.first ].map { |card| theme.ours?(card) }
  end

  it "a carta sem família segue a do monstro que ela cita" do
    blade = traits("Lâmina", type: "Spell", race: nil, text: "Equip only to \"Machina 0\".")
    theme = theme({ blade => 3 }, machina, strangers)

    assert_equal [ [ true, true ], [ false, false ] ], [ machina.last, strangers.first ].map { |card| [ theme.ours?(card), theme.family?(card) ] }
  end

  it "o monstro do Extra Deck de que a escolhida nasce é a base dela" do
    assault = traits("Dragão/Assault Mode", text: "Cannot be Normal Summoned/Set. Must be Special Summoned with \"Assault Mode Activate\". Special Summon 1 \"Dragão\" from your GY.")
    malefic = traits("Dragão Maléfico", text: "Cannot be Normal Summoned/Set. Must be Special Summoned (from your hand) by banishing 1 \"Dragão\" from your Extra Deck.")
    friend = traits("Amigo", text: "If you control \"Dragão\", you can Special Summon this card from your hand.")
    base, other = [ "Dragão", "Outro" ].map { |name| traits(name, types: %w[Synchro]) }

    assert_equal [ [ base ], [ base ], [] ], [ assault, malefic, friend ].map { |seed| theme({ seed => 3 }, base, other).bases }
  end

  it "a carta central do arquétipo é do plano, mesmo sem ser da família" do
    central, stranger = [ "Yellow Gadget", "Archfiend Soldier" ].map { |name| traits(name) }
    theme = theme({ machina.first => 3 }, machina.drop(1), central, stranger)

    assert_equal [ [ true, true ], [ false, false ] ], [ central, stranger ].map { |card| [ theme.central?(card), theme.ours?(card) ] }
  end

  it "no deck começado, a carta que serve em qualquer deck não diz o plano" do
    everywhere = traits("Swords of Revealing Light", type: "Spell", race: nil)
    fan = traits("Fã das Espadas", text: "Add 1 \"Swords of Revealing Light\" from your Deck to your hand.")
    started = theme({ machina.first => 1, everywhere => 1 }, machina.drop(1), fan)

    assert_equal [ true, false ], [ machina.last, fan ].map { |card| started.ours?(card) }
    assert theme({ everywhere => 3 }, fan).ours?(fan)
  end

  it "deck começado só com cartas que servem em qualquer deck não tem plano nenhum" do
    spells = [ "Dark Hole", "Mirror Force", "Monster Reborn" ].map { |name| traits(name, type: "Spell", race: nil) }
    theme = theme(spells.index_with(1), machina, strangers)

    assert_equal [ 0 ], [ *machina, *strangers ].map { |card| theme.follows(card) }.uniq
    assert_empty [ *machina, *strangers ].select { |card| theme.ours?(card) }
  end

  it "uma carta perdida de outra família não vira o plano, e a raça da maioria vira" do
    dinos = group("Dino", 6, race: "Dinosaur")
    lost = traits("Perdido", families: [ CRYSTAL ], race: "Dinosaur")
    spells = group("Magia", 2, type: "Spell", race: nil)
    theme = theme([ *dinos.first(3), lost, *spells ].index_with(1), dinos.drop(3), crystal)

    assert_equal [ false, false ], [ crystal.first, dinos.last ].map { |card| theme.ours?(card) }
    assert_equal [ false, true ], [ crystal.first, dinos.last ].map { |card| theme.asked?(card) }
  end

  it "carta que é menos de um oitavo do deck começado não vira o plano dele" do
    lost = traits("Perdida", text: "Add 1 \"Machina\" monster from your Deck to your hand.")
    others = strangers.first(3).index_with(3)
    plans = [ { lost => 1 }, { lost => 1, **others }, { lost => 2, **others } ].map { |seeds| theme(seeds, machina) }

    assert_equal [ true, false, true ], plans.map { |plan| plan.ours?(machina.last) }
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

  it "a carta da mesma raça combina com a escolhida, e a da raça que é de outro arquétipo combina pela metade" do
    seed, mate, borrowed = [ [], [], [ CRYSTAL ] ].each_with_index.map { |families, number| traits("Robô #{number}", families:, race: "Machine") }
    theme = theme({ seed => 3 }, mate, borrowed, strangers)

    assert_equal [ 1, 0.5, 0 ], [ mate, borrowed, strangers.first ].map { |card| theme.kinship(card) }
  end

  it "três monstros sem família dizem a raça que o jogador quer, e um só não diz" do
    dinos = group("Dino", 4, race: "Dinosaur")

    assert_equal [ true, false ], [ 3, 1 ].map { |size| theme(dinos.first(size).index_with(1), dinos.drop(size)).asked?(dinos.last) }
  end

  it "a coleção é rica quando as cartas do plano enchem o deck, e as da mesma raça só contam quando são boas" do
    seed = traits("Escolhida", families: [ MACHINA ], race: "Machine")
    weak, good = [ 300, 2400 ].map { |attack| group("Robô #{attack}", 6, race: "Machine", attack:) }
    richness = [ weak, good, machina.first(3), machina ].map { |cards| theme({ seed => 3 }, cards, strangers).richness }

    assert_equal [ 0.02, 0.47, 0.36, 1 ], richness.map { |share| share.round(2) }
  end

  it "a carta do grupo que completa o deck combina pela metade, e por inteiro quando a escolhida é uma magia" do
    partner = traits("Par")
    monster, spell = [ traits("Escolhida"), traits("Magia", type: "Spell", race: nil) ].map { |seed| Decks::Theme.new({ seed => 3 }, shelf(seed, partner), Decks::Group.new([ partner ], 1)) }

    assert_equal [ 0.5, 1 ], [ monster, spell ].map { |theme| theme.kinship(partner) }
  end

  it "a magia de um arquétipo de duas famílias segue a família que os monstros dela têm em comum" do
    smile = traits("Sorriso", families: [ 0x125 ], type: "Spell", race: nil)
    smiling = group("Artista Sorridente", 2, families: [ 0x125, 0x9f ])
    artists = group("Artista", 6, families: [ 0x9f ])

    assert theme({ smile => 3 }, smiling, artists).ours?(artists.first)
    refute theme({ smile => 3 }, artists).ours?(artists.first)
  end

  it "quem dá a raça do plano é a escolhida, ou os monstros do arquétipo quando ela é uma magia" do
    seed, spell = traits("Escolhida", race: "Dragon"), traits("Magia", families: [ MACHINA ], type: "Spell", race: nil)
    machines, stranger = group("Machina", 3, families: [ MACHINA ], race: "Machine"), traits("Robô", race: "Machine")
    led = theme({ spell => 3 }, machines, stranger, traits("Fã da Magia", text: "Add 1 \"Magia\" from your Deck to your hand."))

    assert_equal [ [ seed ], machines ], [ theme({ seed => 3, spell => 1 }, machines), led ].map { |plan| plan.leaders.keys }
    assert_equal 1, led.kinship(stranger)
  end

  it "a escolhida faz parte do próprio plano, e o material que vai com ela numa Fusão também" do
    neos, dolphin, avian = [ "Neos", "Dolphin", "Avian" ].map { |name| traits(name) }
    fusion = Decks::Traits.new(Card.new(name: "Aqua Neos", card_type: "Monster", monster_types: %w[Fusion], era: "gx", text: "\"Neos\" + \"Dolphin\""), [])
    theme = theme({ neos => 1 }, dolphin, avian, fusion)

    assert_equal [ 1.5, 1, 0 ], [ neos, dolphin, avian ].map { |card| theme.follows(card) }
  end
end
