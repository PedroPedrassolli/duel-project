module Duel
  module Events
    CONFIRM_DECKTOP = 30
    CONFIRM_CARDS = 31
    CONFIRM_EXTRATOP = 42
    MOVE = 50
    POS_CHANGE = 53
    SET = 54
    SWAP = 55
    FIELD_DISABLED = 56
    SUMMONS = { 60 => "normal", 62 => "special", 64 => "flip" }.freeze
    CHAINING = 70
    CHAIN_SOLVING = 72
    CHAIN_SOLVED = 73
    CHAIN_END = 74
    CHAIN_NEGATED = [ 75, 76 ].freeze
    CARD_SELECTED = 80
    BECOME_TARGET = 83
    DRAW = 90
    LP = { 91 => "damage", 92 => "recover", 94 => "set", 100 => "cost" }.freeze
    ATTACK = 110
    BATTLE = 111
    TOSSES = { 130 => "coin", 131 => "dice" }.freeze
    HAND_RES = 133
    CARD_HINT = 160
    PLAYER_HINT = 165
    HINTS = { 1 => "turn", 2 => "card", 3 => "race", 4 => "attribute", 5 => "number" }.freeze
    DESC_ADD = 6
    DESC_REMOVE = 7
    COIN_EFFECTS = [ 62, 63 ].freeze

    DECK = 0x01
    HAND = 0x02
    FIELD = [ 0x04, 0x08 ].freeze
    GRAVE = 0x10
    BANISHED = 0x20
    EXTRA = 0x40
    OVERLAY = 0x80
    FACE_UP = 0x1 | 0x4

    module_function

    def from(messages)
      messages.each_with_index.filter_map do |message, index|
        message.type == BATTLE ? battle_event(message, messages.first(index)) : event(message)
      end
    end

    def event(message)
      type = message.type
      reader = ByteReader.new(message.payload)
      return card_event(type, reader) if [ MOVE, POS_CHANGE, SET, *SUMMONS.keys ].include?(type)
      return chain_event(type, reader) if [ CHAINING, CHAIN_SOLVING, CHAIN_SOLVED, CHAIN_END, *CHAIN_NEGATED ].include?(type)

      other_event(type, reader, message)
    end

    def card_event(type, reader)
      case type
      when MOVE then { type: "move", code: reader.u32, from: reader.location, to: reader.location, reason: reader.u32 }
      when POS_CHANGE
        { type: "position", code: reader.u32, controller: reader.u8, location: reader.u8, sequence: reader.u8,
          from: reader.u8, to: reader.u8 }
      when SET then { type: "set", code: reader.u32, **reader.location }
      else { type: "summon", kind: SUMMONS.fetch(type), code: reader.u32, **reader.location }
      end
    end

    def chain_event(type, reader)
      case type
      when CHAINING
        event = { type: "chain", code: reader.u32, **reader.location }
        _trigger = reader.bytes(6)
        event.merge(description: reader.u64, link: reader.u32)
      when CHAIN_SOLVING then { type: "chain_solving", link: reader.u8 }
      when CHAIN_SOLVED then { type: "chain_solved", link: reader.u8 }
      when CHAIN_END then { type: "chain_end" }
      else { type: "chain_negated", link: reader.u8 }
      end
    end

    def other_event(type, reader, message)
      case type
      when SWAP then { type: "swap", cards: Array.new(2) { { code: reader.u32, **reader.location } } }
      when FIELD_DISABLED then { type: "locked_zones", zones: locked_zones(reader.u32) }
      when MessageParser::NEW_TURN then { type: "turn", team: reader.u8 }
      when MessageParser::NEW_PHASE then { type: "phase", phase: reader.u16 }
      when MessageParser::WIN then { type: "win", **MessageParser.win(message) }
      when DRAW then draw_event(reader)
      when *LP.keys then { type: "lp", kind: LP.fetch(type), team: reader.u8, amount: reader.u32 }
      when ATTACK then attack_event(reader)
      when CONFIRM_CARDS then reveal_event(reader)
      when CONFIRM_DECKTOP, CONFIRM_EXTRATOP then reveal_event(reader).merge(public: true)
      when CARD_HINT then hint_event(reader)
      when PLAYER_HINT then note_event({ controller: reader.u8 }, reader.u8, reader.u64)
      when *TOSSES.keys then { type: TOSSES.fetch(type), team: reader.u8, results: Array.new(reader.u8) { reader.u8 } }
      when HAND_RES then hands_event(reader.u8)
      when BECOME_TARGET then { type: "target", cards: reader.list { reader.location } }
      when CARD_SELECTED then { type: "selected", cards: reader.list { reader.location } }
      end
    end

    def locked_zones(flag)
      [ 0, 1 ].product(FIELD, [ *0..6 ]).filter_map do |controller, location, sequence|
        bit = (16 * controller) + (location == FIELD.last ? 8 : 0) + sequence
        { controller:, location:, sequence: } if flag[bit] == 1
      end
    end

    def draw_event(reader) = { type: "draw", team: reader.u8, codes: Array.new(reader.u32) { reader.u32.tap { reader.u32 } } }

    def attack_event(reader)
      { type: "attack", attacker: reader.location, target: reader.location.then { |at| at if at[:location].positive? } }
    end

    def battle_event(message, earlier)
      reader = ByteReader.new(message.payload)
      _attacker, attacker_falls = fighter(reader)
      target, target_falls = fighter(reader)
      shields = earlier.reverse_each.lazy.map { |previous| MessageParser.shown_card(previous) }.take_while(&:present?).to_a
      { type: "battle", codes: shields.uniq } if target[:location].positive? && (shields.any? || !(attacker_falls || target_falls))
    end

    def fighter(reader)
      place = reader.location
      _attack_and_defense = reader.bytes(8)
      [ place, reader.u8 == 1 ]
    end

    def reveal_event(reader)
      { type: "reveal", team: reader.u8,
        cards: reader.list { { code: reader.u32, controller: reader.u8, location: reader.u8, sequence: reader.u32 } } }
    end

    def hint_event(reader)
      place = reader.location
      type = reader.u8
      value = reader.u64
      return coin_hint(place, type, value) if COIN_EFFECTS.include?(value) && [ DESC_ADD, DESC_REMOVE ].include?(type)
      return note_event(place, type, value) if [ DESC_ADD, DESC_REMOVE ].include?(type)

      kind = HINTS[type]
      { type: "hint", **place, kind:, value: } if kind
    end

    def coin_hint(place, type, effect) = { type: "hint", **place, kind: "coin", value: type == DESC_ADD ? effect : 0 }

    def note_event(place, type, description) = { type: "note", **place, value: description, added: type == DESC_ADD }

    def hands_event(hands) = { type: "hands", hands: [ hands & 0b11, hands >> 2 ] }

    def revealed(messages, player)
      from(messages).select { |event| event[:type] == "reveal" && (event[:public] || event[:team] == player) }
                    .flat_map { |event| event[:cards] }
    end

    def mask(event, viewer)
      case event[:type]
      when "draw" then event[:team] == viewer ? event : event.except(:codes).merge(count: event[:codes].size)
      when "set" then event[:controller] == viewer ? event : event.merge(code: 0)
      when "move" then visible_move?(event, viewer) ? event : event.merge(code: 0)
      when "position" then event[:controller] == viewer || (event[:from] | event[:to]).anybits?(FACE_UP) ? event : event.merge(code: 0)
      when "target", "selected", "swap" then event.merge(cards: event[:cards].map { |card| seen?(card, viewer) ? card : card.merge(code: 0) })
      when "reveal" then shown_reveal(event, viewer)
      when "hint" then seen?(event, viewer) ? event : event.merge(code: 0)
      else event
      end
    end

    def shown_reveal(event, viewer)
      return event if event[:public] || event[:team] == viewer

      event.merge(cards: event[:cards].map { |card| card[:location] == DECK ? card.merge(code: 0) : card })
    end

    def visible_move?(event, viewer)
      from, to = event.values_at(:from, :to)
      [ from, to ].any? { |place| place[:controller] == viewer && place[:location].positive? } || public?(from) || public?(to)
    end

    def seen?(place, viewer) = place[:controller] == viewer || public?(place)

    def public?(place)
      location = place[:location]
      return true if location == GRAVE || location.anybits?(OVERLAY)
      return place[:position].anybits?(FACE_UP) if FIELD.include?(location) || [ BANISHED, EXTRA ].include?(location)

      false
    end
  end
end
