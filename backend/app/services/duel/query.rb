module Duel
  module Query
    DECK = 0x01
    HAND = 0x02
    MONSTERS = 0x04
    SPELLS = 0x08
    GRAVE = 0x10
    BANISHED = 0x20
    EXTRA = 0x40
    OVERLAY = 0x80
    MONSTER_AND_SPELL_ZONES = 7 + 8

    CODE = 0x1
    POSITION = 0x2
    TYPE = 0x8
    LEVEL = 0x10
    RANK = 0x20
    ATTACK = 0x100
    DEFENSE = 0x200
    BASE_ATTACK = 0x400
    BASE_DEFENSE = 0x800
    EQUIP_CARD = 0x4000
    TARGET_CARD = 0x8000
    OVERLAY_CARD = 0x10000
    COUNTERS = 0x20000
    OWNER = 0x40000
    STATUS = 0x80000
    IS_PUBLIC = 0x100000
    SCALE = 0x200000
    LAST = 0x80000000
    CARD_FLAGS = CODE | POSITION | TYPE | LEVEL | RANK | ATTACK | DEFENSE | BASE_ATTACK | BASE_DEFENSE | EQUIP_CARD | TARGET_CARD |
                 OVERLAY_CARD | COUNTERS | OWNER | STATUS | IS_PUBLIC | SCALE
    TABLE_FLAGS = CODE | POSITION | TYPE | ATTACK | DEFENSE
    TABLE_CARD = "x6L<x6L<x6L<x6l<x6l<"
    TABLE_CARD_SIZE = 63
    DISABLED = 0x1
    PLACE = "CCL<L<"
    PLACE_SIZE = 10

    module_function

    def cards(bytes)
      reader = ByteReader.new(bytes)
      finish = reader.u32 + 4
      cards = []
      cards << card(reader) while reader.offset < finish
      cards
    end

    def table(bytes)
      cards = []
      offset = 4
      while offset < bytes.bytesize
        empty = bytes.unpack1("S<", offset:).zero?
        cards << (%i[code position type atk def].zip(bytes.unpack(TABLE_CARD, offset:)).to_h unless empty)
        offset += empty ? 2 : TABLE_CARD_SIZE
      end
      cards
    end

    def card(reader)
      size = reader.u16
      return if size.zero?

      card = {}
      loop do
        field = reader.u32
        break if field == LAST

        value = reader.bytes(size - 4)
        case field
        when CODE then card[:code] = value.unpack1("L<")
        when POSITION then card[:position] = value.unpack1("L<")
        when TYPE then card[:type] = value.unpack1("L<")
        when LEVEL, RANK then card[:level] = [ card[:level].to_i, value.unpack1("L<") ].max
        when ATTACK then card[:atk] = value.unpack1("l<")
        when DEFENSE then card[:def] = value.unpack1("l<")
        when BASE_ATTACK then card[:base_atk] = value.unpack1("l<")
        when BASE_DEFENSE then card[:base_def] = value.unpack1("l<")
        when EQUIP_CARD then card[:equip] = place(value)
        when TARGET_CARD then card[:targets] = places(value)
        when OVERLAY_CARD then card[:overlay] = value.byteslice(4..).unpack("L<*")
        when COUNTERS then card[:counters] = counters(value)
        when OWNER then card[:owner] = value.getbyte(0)
        when STATUS then card[:disabled] = value.unpack1("L<").anybits?(DISABLED)
        when SCALE then card[:scale] = value.unpack1("L<")
        when IS_PUBLIC then card[:public] = value.getbyte(0) == 1
        end
        size = reader.u16
      end
      card
    end

    def place(bytes)
      controller, location, sequence = bytes.unpack(PLACE)
      { controller:, location:, sequence: } if location.positive?
    end

    def places(bytes)
      Array.new(bytes.unpack1("L<")) { |index| place(bytes.byteslice(4 + (index * PLACE_SIZE), PLACE_SIZE)) }.compact
    end

    def counters(bytes) = bytes.byteslice(4..).unpack("L<*").sum { |counter| counter >> 16 }

    def field(bytes)
      reader = ByteReader.new(bytes)
      _options = reader.u32
      Array.new(2) do
        lp = [ reader.i32, 0 ].max
        MONSTER_AND_SPELL_ZONES.times { _position_and_materials = reader.bytes(5) if reader.u8 == 1 }
        { lp:, deck: reader.u32, hand: reader.u32, grave: reader.u32, banished: reader.u32, extra: reader.u32 }.tap { reader.u32 }
      end
    end
  end
end
