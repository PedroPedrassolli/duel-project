module Bots
  module Glance
    FACE_DOWN = 0x2 | 0x8
    DEFENSE = 0x4 | 0x8
    LISTS = Duel::View::PROMPT_LISTS
    UNSEEN = [ Duel::Query::DECK, Duel::Query::HAND, Duel::Query::EXTRA ].freeze

    module_function

    def view(engine, team, turn:, turn_team:, phase:, prompt:, events: [])
      lp = engine.query_field.map { |side| side[:lp] }
      sides = [ 0, 1 ].map { |side| side(engine, side, team).merge(lp: lp[side]) }
      { turn:, turn_team:, phase:, prompt: hide(prompt, team), events: events.map { |event| Duel::Events.mask(event, team) }, sides: }
    end

    def hide(prompt, viewer)
      prompt.to_h { |key, value| [ key, LISTS.include?(key) ? value.map { |card| hidden?(card, viewer) ? card.merge(code: 0) : card } : value ] }
    end

    def hidden?(card, viewer)
      return false if card[:controller] == viewer || card[:location].anybits?(Duel::Query::OVERLAY)

      UNSEEN.include?(card[:location]) || card[:position].to_i.anybits?(FACE_DOWN)
    end

    def side(engine, side, viewer)
      spells = cards(engine, side, Duel::Query::SPELLS, viewer)
      { monsters: cards(engine, side, Duel::Query::MONSTERS, viewer).first(engine.monster_zones), spells: spells.first(5), field_spell: spells[5] }
    end

    def cards(engine, side, location, viewer)
      engine.query_table(side, location).map { |card| card && seen(card, side == viewer) }
    end

    def seen(card, mine)
      face_down = card[:position].anybits?(FACE_DOWN)
      shown = { face_down:, defense: card[:position].anybits?(DEFENSE) }
      face_down && !mine ? shown : shown.merge(card.slice(:code, :atk, :def))
    end
  end
end
