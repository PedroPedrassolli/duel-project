require "test_helper"

class Decks::PurposeTest < ActiveSupport::TestCase
  include PoolCards

  def purpose(name)
    add_cards([ name ])
    Decks::Purpose.new(Card.find_by!(name:))
  end

  def uses(name) = purpose(name).uses.map { |use| use.map(&:text) }
  def gates(name) = purpose(name).gates.map(&:text)

  it "a magia pede tudo o que a frase dela cita, e não uma coisa só" do
    assert_equal [ [ "1 face-up Attack Position \"Elemental HERO Bubbleman\"", "\"Elemental HERO Bubbleman\"", "1 \"Elemental HERO\" monster" ] ], uses("Bubble Shuffle")
  end

  it "o que a carta exige para ser ativada, equipada ou invocada vale para todos os efeitos" do
    assert_equal [ "face-up \"Elemental HERO Bubbleman\"" ], gates("Bubble Illusion").map { |text| text.sub("Hero", "HERO") }
    assert_equal [ "\"Elemental HERO Neos\"" ], gates("Neos Force")
    assert_equal [ "1 face-up \"Elemental HERO Neos\"", "1 face-up \"Yubel\"" ], gates("Neos Wiseman")
    assert(purpose("Neos Force").choices.all? { |requests| requests.first.text == "\"Elemental HERO Neos\"" })
  end

  it "cada efeito é uma escolha: basta um deles servir" do
    assert_equal [ [ "1 \"Neo Space\"" ] ], uses("Neo Space Pathfinder")
    assert_equal [ [ "1 \"Helios - The Primordial Sun\"" ], [] ], uses("Macro Cosmos")
  end

  it "o próprio nome, as fichas, as exceções e o que atinge o rival não são pedidos" do
    assert_equal [ [] ], uses("Dark Hole")
    assert_equal [ [] ], uses("Stray Lambs")
    assert_equal [ [ "1 \"Fluffal\" monster" ], [ "\"Frightfur\" Fusion Monster", "1 Fusion Monster" ] ], uses("Fluffal Penguin")
  end

  it "o monstro que não é do atributo só é pedido quando sai do próprio deck, da mão ou do Cemitério" do
    assert_equal [ "WATER monsters", "\"Aquaactress\" monsters" ], uses("Aquarium Stage").first(2).flatten
    assert_includes uses("Mariamne, the True Dracophoenix").flatten, "1 non-WIND Wyrm monster"
  end

  it "nome de carta com Card, Monster ou Counter no meio continua sendo nome" do
    assert_equal [ "\"The Fang of Critias\"", "\"Crush Card Virus\"" ], gates("Doom Virus Dragon")
  end

  it "não poder ser usada como material não é condição para entrar em campo" do
    assert_empty gates("Heroic Challenger - Double Lance")
  end

  it "sabe quando a carta só chama outra cópia dela" do
    assert_equal([ true, false, false ], [ "Hydrogeddon", "Elemental HERO Sparkman", "Neo Space Pathfinder" ].map { |name| purpose(name).calls_itself? })
  end

  it "quem ajuda uma invocação pede o monstro que ela traz, mesmo quando o texto fala de outro jeito" do
    assert_equal [ "1 Fusion Monster", "DARK Fusion Monster" ], uses("The Dark - Hex-Sealed Fusion").flatten
    assert_equal [ [ "Level 7 or higher LIGHT monster" ] ], uses("Kaiser Sea Horse")
    assert_includes uses("Red Nova").last, "1 Synchro Monster"
  end

  it "a frase que só completa a anterior não é um efeito a mais" do
    assert_equal [ [ "1 Fiend Fusion Monster" ] ], uses("Dark Fusion").map { |use| use.first(1) }
    assert_equal 1, uses("Odd-Eyes Fusion").size
    wall = Card.new(name: "Clear Wall", card_type: "Spell", text: "This card is destroyed if there are no \"Clear World\" on the field.")

    assert_equal [ "\"Clear World\"" ], Decks::Purpose.new(wall).gates.map(&:text)
  end

  it "o monstro que se destrói sem uma carta em campo pede essa carta" do
    assert_equal [ [ "face-up Field Spell" ], [ "1 \"Cyber End Dragon\"", "face-up Field Spell" ] ], [ "Earthbound Immortal Ccapac Apu", "Malefic Cyber End Dragon" ].map { |name| gates(name) }
  end

  it "só poder ter um da família em campo é limite, e não pedido" do
    assert_empty uses("Malefic Cyber End Dragon").flatten
  end

  it "monstro sem efeito não pede nada, e o do Extra Deck não conta os materiais" do
    assert_equal [ [ [] ], [ [] ] ], [ "Elemental HERO Sparkman", "Elemental HERO Flame Wingman" ].map { |name| purpose(name).choices }
  end

  it "quem ajuda uma Invocação-Link pede um Link, e a carta com aspas no nome não pede a si mesma" do
    assert_includes uses("Micro Coder").flatten, "1 Link Monster"
    assert_empty gates("World Legacy - \"World Chalice\"")
  end
end
