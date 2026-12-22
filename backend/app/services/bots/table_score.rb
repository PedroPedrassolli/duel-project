module Bots
  module TableScore
    FACE_UP_ATTACK = 0x1
    FACE_UP_DEFENSE = 0x4
    FACE_DOWN = 700
    THEIR_FACE_DOWN = 900
    THEIR_MONSTER = 600
    HAND_CARD = 450
    SPELL = 300
    THEIR_SPELL = 500
    LP_WEIGHT = 0.15
    WINNING_ATTACK = 9000

    module_function

    def call(engine, team)
      mine, theirs = [ team, 1 - team ].map { |side| engine.query_location(side, Duel::Query::MONSTERS).compact }
      lp = engine.query_field.map { |side| side[:lp] }
      score = mine.sum { |card| my_monster(card) } - theirs.sum { |card| their_monster(card) }
      score += (HAND_CARD * count(engine, team, Duel::Query::HAND)) + (SPELL * count(engine, team, Duel::Query::SPELLS))
      score -= THEIR_SPELL * count(engine, 1 - team, Duel::Query::SPELLS)
      score += WINNING_ATTACK if theirs.empty? && attack(mine) >= lp[1 - team]
      score + (lp[team] * LP_WEIGHT)
    end

    def my_monster(card)
      case card[:position]
      when FACE_UP_ATTACK then positive(card[:atk])
      when FACE_UP_DEFENSE then positive(card[:def]) * 0.7
      else FACE_DOWN
      end
    end

    def their_monster(card)
      card[:position].anybits?(FACE_UP_ATTACK | FACE_UP_DEFENSE) ? THEIR_MONSTER + positive(card[:atk]) : THEIR_FACE_DOWN
    end

    def attack(cards) = cards.sum { |card| card[:position] == FACE_UP_ATTACK ? positive(card[:atk]) : 0 }

    def count(engine, team, location) = engine.query_location(team, location).compact.size

    def positive(value) = [ value.to_i, 0 ].max
  end
end
