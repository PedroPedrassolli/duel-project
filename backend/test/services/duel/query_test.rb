require "test_helper"

class Duel::QueryTest < ActiveSupport::TestCase
  describe "na engine de verdade" do
    let(:recording) { Duel::HealthCheck.recording }
    let(:engine) { Duel::Engine.new(seed: recording[:seed], decks: recording[:decks]).start.tap(&:advance) }

    after { engine.close }

    it "no começo, cada lado tem 8000 de PV, a mão inicial e o resto no deck" do
      field = engine.query_field

      assert_equal [ 8000, 8000 ], field.pluck(:lp)
      field.each_with_index do |side, team|
        assert_equal recording[:decks][team][:main].size, side[:deck] + side[:hand]
        assert_operator side[:hand], :>=, 5
        assert_equal [ 0, 0 ], side.values_at(:grave, :banished)
      end
    end

    it "a mão traz o código das cartas, e as zonas vazias vêm como nil" do
      hand = engine.query_location(1, Duel::Query::HAND)

      assert_equal engine.query_field[1][:hand], hand.size
      assert(hand.all? { |card| recording[:decks][1][:main].include?(card[:code]) })
      assert_equal [ nil ] * 7, engine.query_location(1, Duel::Query::MONSTERS)
      assert(hand.all? { |card| card[:owner] == 1 && card.key?(:base_atk) })
    end

    it "a leitura curta da mesa traz o mesmo código, posição, tipo, ATK e DEF, e as zonas vazias" do
      [ Duel::Query::HAND, Duel::Query::MONSTERS, Duel::Query::EXTRA ].each do |location|
        complete = engine.query_location(0, location).map { |card| card&.slice(:code, :position, :type, :atk, :def) }

        assert_equal complete, engine.query_table(0, location)
      end
    end
  end

  describe ".field" do
    def side(lp) = [ lp ].pack("l<") + ("\x00" * 15) + [ 30, 5, 2, 0, 0, 0 ].pack("L<*")

    it "PV abaixo de zero aparece como 0, não como 4294967096 (GXP-78)" do
      bytes = [ 0 ].pack("L<") + side(-200) + side(8000)

      assert_equal [ 0, 8000 ], Duel::Query.field(bytes).pluck(:lp)
    end
  end

  describe ".cards" do
    def field(flag, value) = [ 4 + value.bytesize, flag ].pack("S<L<") + value
    def last = [ 4, Duel::Query::LAST ].pack("S<L<")

    it "lê código, posição, ATK/DEF negativos e se está à vista, pulando o que não conhece" do
      card = field(Duel::Query::CODE, [ 46_986_414 ].pack("L<")) + field(0x40, [ 32 ].pack("L<")) +
             field(Duel::Query::ATTACK, [ -2 ].pack("l<")) + field(Duel::Query::IS_PUBLIC, "\x01") + last
      empty = [ 0 ].pack("S<")
      body = empty + card

      assert_equal [ nil, { code: 46_986_414, atk: -2, public: true } ], Duel::Query.cards([ body.bytesize ].pack("L<") + body)
    end

    it "lê ATK original, dono, carta negada, marcadores e as cartas ligadas (equipamento e alvos)" do
      place = ->(controller, location, sequence) { [ controller, location, sequence, 1 ].pack("CCL<L<") }
      card = field(Duel::Query::BASE_ATTACK, [ 2100 ].pack("l<")) + field(Duel::Query::OWNER, "\x01") +
             field(Duel::Query::STATUS, [ 0x1 | 0x100 ].pack("L<")) +
             field(Duel::Query::COUNTERS, [ 2, 0x1 | (2 << 16), 0x9 | (1 << 16) ].pack("L<*")) +
             field(Duel::Query::EQUIP_CARD, place.call(0, Duel::Query::MONSTERS, 3)) +
             field(Duel::Query::TARGET_CARD, [ 2 ].pack("L<") + place.call(1, Duel::Query::MONSTERS, 0) + place.call(1, Duel::Query::SPELLS, 4)) + last
      plain = field(Duel::Query::EQUIP_CARD, ("\x00" * 10)) + field(Duel::Query::STATUS, [ 0x100 ].pack("L<")) +
              field(Duel::Query::COUNTERS, [ 0 ].pack("L<")) + field(Duel::Query::TARGET_CARD, [ 0 ].pack("L<")) + last
      body = card + plain

      read, other = Duel::Query.cards([ body.bytesize ].pack("L<") + body)
      assert_equal({ base_atk: 2100, owner: 1, disabled: true, counters: 3,
                     equip: { controller: 0, location: Duel::Query::MONSTERS, sequence: 3 },
                     targets: [ { controller: 1, location: Duel::Query::MONSTERS, sequence: 0 },
                                { controller: 1, location: Duel::Query::SPELLS, sequence: 4 } ] }, read)
      assert_equal({ equip: nil, disabled: false, counters: 0, targets: [] }, other)
    end

    it "lê o tipo, a escala e as cartas embaixo do monstro Xyz" do
      body = field(Duel::Query::TYPE, [ 0x1000002 ].pack("L<")) + field(Duel::Query::OVERLAY_CARD, [ 2, 11, 22 ].pack("L<*")) +
             field(Duel::Query::SCALE, [ 8 ].pack("L<")) + last

      assert_equal [ { type: 0x1000002, overlay: [ 11, 22 ], scale: 8 } ], Duel::Query.cards([ body.bytesize ].pack("L<") + body)
    end

    it "buffer cortado no meio dá erro" do
      body = field(Duel::Query::CODE, [ 1 ].pack("L<"))

      assert_raises(Duel::ByteReader::TruncatedError) { Duel::Query.cards([ body.bytesize + 4 ].pack("L<") + body) }
    end
  end
end
