module Bots
  module TableScore
    ATTACK = 0x1
    DEFENSE = 0x4
    FACE_DOWN = 0x2 | 0x8
    TRAP = 0x4
    QUICKPLAY = 0x10000

    STARTING_LP = 8000
    LOW_LP = 1500
    LP = 0.17
    MISSING_LP = 0.2
    ATTACK_POINTS = 0.12
    STRONGEST = 0.3
    DEFENSE_POINTS = 0.2
    DEFENDER = 100
    HIDDEN_MONSTER = 250
    HAND_CARD = 100
    OPEN_SPELL = 90
    READY_TRAP = 180
    SET_SPELL = 60

    module_function

    def call(engine, team)
      lp = engine.query_field.map { |side| side[:lp] }
      side(engine, team, lp[team]) { |card| my_spell(card) } - side(engine, 1 - team, lp[1 - team]) { |card| their_spell(card) }
    end

    def side(engine, team, lp, &)
      monsters = cards(engine, team, Duel::Query::MONSTERS)
      attacks = monsters.filter_map { |card| positive(card[:atk]) if card[:position] == ATTACK }
      ([ lp, STARTING_LP ].min * LP) - ([ LOW_LP - lp, 0 ].max * MISSING_LP) +
        (attacks.sum * ATTACK_POINTS) + (attacks.max.to_i * STRONGEST) + monsters.sum { |card| guard(card) } +
        (HAND_CARD * cards(engine, team, Duel::Query::HAND).size) + cards(engine, team, Duel::Query::SPELLS).sum(&)
    end

    def guard(card)
      case card[:position]
      when ATTACK then 0
      when DEFENSE then DEFENDER + (positive(card[:def]) * DEFENSE_POINTS)
      else HIDDEN_MONSTER
      end
    end

    def my_spell(card)
      return OPEN_SPELL if card[:position].nobits?(FACE_DOWN)

      card[:type].anybits?(TRAP | QUICKPLAY) ? READY_TRAP : SET_SPELL
    end

    def their_spell(card) = card[:position].anybits?(FACE_DOWN) ? READY_TRAP : OPEN_SPELL

    def cards(engine, team, location) = engine.query_location(team, location).compact

    def positive(value) = [ value.to_i, 0 ].max
  end
end
