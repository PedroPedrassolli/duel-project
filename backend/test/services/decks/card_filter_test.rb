require "test_helper"

class Decks::CardFilterTest < ActiveSupport::TestCase
  def monster(name = "Monstro", race: "Warrior", card_attribute: "DARK", level: 4, codes: [])
    Decks::Traits.new(Card.new(name:, card_type: "Monster", monster_types: %w[Effect], race:, card_attribute:, level:), codes)
  end

  def accepts?(text, traits) = Decks::CardFilter.new(text).accepts?(traits)

  it "entende nome, raça, atributo e nível" do
    assert accepts?("1 \"Kozmo\" monster", monster("Kozmo Farmgirl", codes: [ 0xd2 ]))
    refute accepts?("1 \"Kozmo\" monster", monster)
    assert_equal [ true, false ], [ "Warrior", "Dragon" ].map { |race| accepts?("1 Warrior monster", monster(race:)) }
    assert_equal [ true, false ], [ "DARK", "LIGHT" ].map { |card_attribute| accepts?("2 DARK monsters", monster(card_attribute:)) }
    assert_equal [ true, false ], [ 4, 5 ].map { |level| accepts?("2 Level 4 monsters", monster(level:)) }
  end

  it "conhece o Tipo de todos os monstros do jogo, fora o Ilusão, que só tem uma carta" do
    seeds = Rails.root.join("db/seeds/jogo")
    races = [ "cartas.yml", *GameData::Pool::NEW_CARDS ].flat_map { |file| YAML.safe_load_file(seeds.join(file)).pluck("raca") }.compact.uniq

    assert_equal [ "Illusion" ], races - Decks::CardFilter::RACES
  end

  it "a família é a do código da carta, e não um pedaço do nome" do
    refute accepts?("1 \"Scrap\" monster", monster("Scrap-Iron Golem"))
    assert accepts?("1 \"Scrap\" monster", monster("Scrap Beast", codes: [ 0x24 ]))
    assert accepts?("1 \"Hole\" card", monster("Bottomless Trap Hole", codes: [ 0x4c ]))
    assert accepts?("1 \"Família Inventada\" monster", monster("Família Inventada Azul"))
  end

  it "o nível pode ter um limite" do
    assert_equal [ true, true, false ], [ 3, 4, 5 ].map { |level| accepts?("1 Level 4 or lower monster", monster(level:)) }
    assert_equal [ false, true, true ], [ 4, 5, 8 ].map { |level| accepts?("1 Level 5 or higher monster", monster(level:)) }
  end

  it "Link não tem Nível, então não passa por Nível 4 ou menos" do
    refute accepts?("1 Level 4 or lower monster", monster(level: nil))
    assert accepts?("1 Warrior monster", monster(level: nil))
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

  it "Ciberso é um tipo, e Link não tem nível" do
    assert accepts?("1 Cyberse monster", monster(race: "Cyberse"))
    refute accepts?("1 Cyberse monster", monster)
    refute accepts?("1 Level 4 or lower monster", Decks::Traits.new(Card.new(name: "Decode Talker", card_type: "Monster", monster_types: %w[Link Effect], link: 3), []))
  end

  it "conhece todo tipo de monstro das épocas novas, menos o Illusion, que só nasceu depois delas" do
    races = GameData::Pool.new_cards(Rails.root.join("db/seeds/jogo")).select { |card| card["tipo"] == "Monster" }.pluck("raca").uniq

    assert_equal %w[Illusion], races - Decks::CardFilter::RACES
  end
end
