require "test_helper"

class Duel::LinkArrowsTest < ActiveSupport::TestCase
  TOP = 0x80
  BOTTOM = 0x2
  BOTTOM_SIDES = 0x1 | 0x4
  SIDES = 0x8 | 0x20

  def zones(...) = Duel::LinkArrows.zones(...)

  it "da zona adicional da esquerda, as setas caem na 1ª e na 3ª zona e na frente do rival" do
    assert_equal [ [ 0, 0 ], [ 0, 2 ] ], zones(0, 5, BOTTOM_SIDES)
    assert_equal [ [ 1, 3 ] ], zones(0, 5, TOP)
    assert_equal [ [ 1, 1 ] ], zones(0, 6, TOP)
  end

  it "ao lado da zona adicional e atrás da zona comum não há zona de monstro" do
    assert_empty zones(0, 5, SIDES)
    assert_empty zones(0, 2, BOTTOM)
    assert_equal [ [ 0, 1 ] ], zones(0, 0, SIDES)
  end

  it "da zona comum, a seta para cima chega à zona adicional da mesma coluna" do
    assert_equal [ [ 1, 5 ] ], zones(1, 1, TOP)
    assert_empty zones(1, 2, TOP)
  end

  it "a mesma zona adicional tem um número para cada lado" do
    assert_equal [ [ 1, 6 ], [ 0, 5 ] ], [ [ 0, 5 ], [ 1, 6 ] ].map { |zone| Duel::LinkArrows.same_place(zone) }
    assert_nil Duel::LinkArrows.same_place([ 0, 2 ])
  end

  it "dá as mesmas zonas que a engine, em toda zona e com toda seta sozinha" do
    links = { 0x2 => 98_978_921, 0x85 => 1_861_629, 0xaa => 5_043_010, 0x28 => 22_862_454, 0x5 => 77_637_979, 0x82 => 53_413_628 }
    links.each do |arrows, code|
      (0..6).each { |sequence| assert_equal engine_zones(code, sequence), zones(0, sequence, arrows).to_set, "c#{code} na zona #{sequence}" }
    end
  end

  def engine_zones(code, sequence)
    puzzle = DuelPuzzle.new([ [ 0, code, Duel::Query::MONSTERS, sequence, DuelPuzzle::FACE_UP_ATTACK ] ], links: true).start
    mask = puzzle.linked_zones(0)
    seen = (0..6).select { |zone| mask[zone] == 1 }.map { |zone| [ 0, zone ] } + (0..4).select { |zone| mask[16 + zone] == 1 }.map { |zone| [ 1, zone ] }
    seen.to_set
  end
end
