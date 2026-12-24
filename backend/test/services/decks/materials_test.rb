require "test_helper"

class Decks::MaterialsTest < ActiveSupport::TestCase
  def monster(name = "Monstro", types: %w[Effect], **card) = Decks::Traits.new(Card.new(name:, card_type: "Monster", monster_types: types, **card), [])
  def materials(text, type) = Decks::Materials.new(monster("Alvo", types: [ type ], text:))

  it "cada material da Fusão precisa de um monstro que sirva" do
    fusion = materials("\"Gem-Knight Garnet\" + 1 Rock monster", "Fusion")
    garnet, rock = monster("Gem-Knight Garnet", race: "Pyro"), monster("Pedra", race: "Rock")

    assert fusion.in?([ garnet, rock ])
    refute fusion.in?([ garnet ])
    assert fusion.accepts?(rock)
    refute fusion.accepts?(monster("Outro", race: "Fiend"))
  end

  it "o Sincro separa o Regulador dos outros, cada um com a sua condição" do
    goddess = materials("1 LIGHT Tuner + 2+ non-Tuner DARK monsters", "Synchro")
    light, dark = [ "LIGHT", "DARK" ].map { |card_attribute| monster(types: %w[Tuner], card_attribute:) }

    assert_equal [ true, false ], [ goddess.tuner?(light), goddess.tuner?(dark) ]
    assert_equal [ true, false ], [ goddess.other?(monster(card_attribute: "DARK")), goddess.other?(monster(card_attribute: "LIGHT")) ]
    refute goddess.other?(dark)
    assert materials("\"Junk Synchron\" + 1 or more non-Tuner monsters", "Synchro").tuner?(monster("Junk Synchron", types: %w[Tuner]))
  end

  it "separa os monstros que servem para cada parte e quantos ela pede" do
    machine, dragon = monster("Máquina", race: "Machine"), monster("Dragão", race: "Dragon")

    assert_equal [ [ 1, [ machine ] ], [ 2, [ dragon ] ] ], materials("1 Machine monster + 2 Dragon monsters", "Fusion").pieces([ dragon, machine ])
  end

  it "magia nunca é material" do
    spell = Decks::Traits.new(Card.new(name: "Magia", card_type: "Spell", monster_types: []), [])

    refute materials("2 monsters", "Fusion").accepts?(spell)
  end
end
