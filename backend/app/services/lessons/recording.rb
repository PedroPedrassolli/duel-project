module Lessons
  class Recording
    class Broken < StandardError; end
    YOU = 0
    SIDES = { "voce" => 0, "oponente" => 1 }.freeze
    ZONES = { "mao" => Duel::Query::HAND, "monstros" => Duel::Query::MONSTERS, "magias" => Duel::Query::SPELLS,
              "cemiterio" => Duel::Query::GRAVE, "extra" => Duel::Query::EXTRA }.freeze
    POSITIONS = { "ataque" => 0x1, "virada_defesa" => 0x8, "defesa" => 0x4, "baixada" => 0xa, "aberta" => 0x5 }.freeze
    USUAL = { "monstros" => "ataque", "magias" => "baixada" }.freeze
    FILLER = "Mystical Elf"

    def initialize(lesson)
      @lesson = lesson
      names = lesson.card_names
      @codes = Card.where(name: names).pluck(:name, :engine_code).to_h
      missing = names - @codes.keys
      raise Broken, "#{lesson.id}: cartas fora do catálogo: #{missing.join(", ")}" if missing.any?
    end

    def states
      cache = Duel::EngineCache.new(1)
      match = build_match
      game = Matches::Game.new(match, cache:, board: { cards:, lp: @lesson.lp }, opponent: Opponent.new(@lesson.opponent_plays, @codes))
      game.open_lesson
      states = @lesson.steps.map do |step|
        choice = Move.new(step.play, @codes).choice(question(match, step))
        shown = state(match, game).merge(answer: choice)
        game.follow_lesson(YOU, choice)
        shown
      end
      raise Broken, "#{@lesson.id}: o duelo não terminou com a sua vitória" unless match.winner_team == YOU && match.finish_reason == "duel"

      states << state(match, game)
    ensure
      cache&.clear
    end

    private

    def question(match, step)
      raise Broken, "#{@lesson.id}: o duelo acabou antes de \"#{step.text}\"" unless match.dueling?
      raise Broken, "#{@lesson.id}: a vez não é do jogador" unless match.prompt_team == YOU

      match.prompt.deep_symbolize_keys.then { |prompt| prompt.merge(type: prompt[:type].to_sym) }
    end

    def build_match
      match = Match.new(seed: [ 1, 2, 3, 4 ], destiny_draw: false, banlist: false, decision_seconds: nil, turn_time_left: 0, started_at: Time.current,
                        pendulum: Duel::Engine.pendulum?(@codes.values))
      match.players.build(team: 0, seat: 0, deck: deck("voce"))
      match.players.build(team: 1, seat: 1, deck: deck("oponente"), character: "licao")
      match
    end

    def deck(side) = { main: (@lesson.deck(side) + [ FILLER ] * 5).map { |name| @codes.fetch(name) }.reverse, extra: [], destiny: [] }

    def cards
      SIDES.flat_map do |side, team|
        ZONES.flat_map do |zone, location|
          @lesson.zone(side, zone).each_with_index.map do |entry, index|
            name, position = entry.is_a?(Hash) ? entry.first : [ entry, USUAL.fetch(zone, "virada_defesa") ]
            { team:, code: @codes.fetch(name), location:, sequence: sequence(zone, index), position: POSITIONS.fetch(position) }
          end
        end
      end
    end

    def sequence(zone, index) = %w[monstros magias].include?(zone) ? Matches::AutoPlace::ORDER[index] : index

    def state(match, game)
      { status: match.status, winner_team: match.winner_team, finish_reason: match.finish_reason, seq: match.responses.size, you: YOU,
        view: game.view(YOU), frames: match.frames }
    end
  end
end
