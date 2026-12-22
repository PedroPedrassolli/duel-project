require "test_helper"

class Duel::DeclarableTest < ActiveSupport::TestCase
  Card = Duel::CardDatabase::Card
  MONSTER = 0x1
  MACHINE = 0x20
  EARTH = 0x1

  def card(**changes)
    Card.new(code: 10, alias_code: 0, setcodes: [ 0x1034 ], type: 0x21, level: 4, lscale: 0, rscale: 0, attack: 0, defense: 0, link_marker: 0, race: MACHINE, attribute: EARTH)
        .with(**changes)
  end

  def operator(number) = (0x40000000 | number) << 32
  def allows?(*opcodes, on: card) = Duel::Declarable.new(opcodes).allows?(on)

  it "confere tipo, raça, atributo, código e arquétipo, sozinhos ou juntos" do
    is_type, is_race, is_attribute, is_code, is_set = [ 0x102, 0x103, 0x104, 0x100, 0x101 ].map { |number| operator(number) }
    both, either, deny = [ 0x4, 0x5, 0x7 ].map { |number| operator(number) }

    assert allows?(MONSTER, is_type, MACHINE, is_race, both)
    assert_not allows?(MONSTER, is_type, 0x2000, is_race, both)
    assert allows?(EARTH, is_attribute, 0x2000, is_race, either)
    assert_equal [ true, false ], [ allows?(10, is_code), allows?(11, is_code) ]
    assert_equal [ true, true, false ], [ allows?(0x34, is_set), allows?(0x1034, is_set), allows?(0x2034, is_set) ]
    assert_equal [ false, true ], [ allows?(10, is_code, deny), allows?(11, is_code, deny) ]
  end

  it "faz as contas da engine com o valor da carta" do
    get_type, get_code = operator(0x107), operator(0x105)
    band, add, minus, flip = [ 0x8, 0x0, 0x6, 0x10 ].map { |number| operator(number) }

    assert allows?(get_type, 0x20, band)
    assert_not allows?(get_type, 0x40, band)
    assert_not allows?(get_code, 10, minus, add)
    assert_not allows?(0, flip, 1, add)
  end

  it "ficha e arte alternativa só valem quando a pergunta deixa; carta que não existe e pergunta vazia, nunca" do
    token = card(type: 0x4011)
    reprint = card(alias_code: 9)

    assert_equal [ false, true ], [ allows?(1, on: token), allows?(1, operator(0x15), on: token) ]
    assert_equal [ false, true ], [ allows?(1, on: reprint), allows?(1, operator(0x14), on: reprint) ]
    assert_not allows?(1, on: nil)
    assert_not allows?
  end
end
