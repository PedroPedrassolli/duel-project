require "test_helper"

class Decks::ExtraToolsTest < ActiveSupport::TestCase
  Plan = Data.define(:cards) do
    def ours?(traits) = cards.include?(traits)
    def asked?(_traits) = false
  end

  def traits(name, types: [], race: "Dragon", **card) = Decks::Traits.new(Card.new(name:, card_type: "Monster", monster_types: types, race:, level: 4, **card), [])
  def xyz(name, text) = traits(name, types: %w[Xyz], text:)

  let(:dragons) { Array.new(3) { |number| traits("Dragão #{number}") } }
  let(:warriors) { Array.new(3) { |number| traits("Guerreiro #{number}", race: "Warrior") } }
  let(:castel) { xyz("Castel, the Skyblaster Musketeer", "2 Level 4 monsters") }
  let(:for_dragons) { xyz("Xyz de Dragão", "2 Level 4 Dragon monsters") }
  let(:unknown) { xyz("Sem propósito", "2 Level 4 monsters") }

  def best(plan, planned = 0) = Decks::ExtraTools.new(Plan.new(plan), (dragons + warriors).index_with(3)).best([ unknown, castel, for_dragons ], planned)

  it "o que pede a raça do plano vem antes do que serve em qualquer deck, e o resto fica de fora" do
    assert_equal [ for_dragons, castel ], best(dragons)
  end

  it "o que pede uma raça que o plano não tem fica de fora" do
    assert_equal [ [ castel ], [ castel ] ], [ warriors, [] ].map { |plan| best(plan) }
  end

  it "só completa o que falta para três" do
    assert_equal [ [ for_dragons, castel ], [ for_dragons ], [] ], [ 1, 2, 3 ].map { |planned| best(dragons, planned) }
  end
end
