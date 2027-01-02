module Bots
  class Rehearsal
    Step = Data.define(:question, :move, :choice)
    Result = Data.define(:score, :steps)
    DARING = 0.5
    LISTS = %i[summonable spsummonable activatable attackable cards must selectable chains].freeze

    def self.question(prompt, team)
      cards = LISTS.map { |key| prompt[key]&.map { |card| card[:controller] == team ? card[:code] : card.values_at(:controller, :location, :sequence) } }
      [ prompt[:type].to_sym, cards, prompt[:options], prompt[:code] ]
    end

    attr_reader :team, :random, :codes

    def initialize(session:, runs:, team:, random:, codes:)
      @session = session
      @runs = runs
      @team = team
      @random = random
      @codes = codes
    end

    def best_steps(old_steps, deadline:, **moment)
      @session.rehearse(@team) do |engine, messages|
        play = lambda do |opening, daring: DARING|
          Duel::Arena.rewind
          TurnRun.new(engine, messages, self, daring:, **moment).play(opening)
        end
        best = play.call(old_steps.filter_map(&:move), daring: 0)
        (1...@runs).each do |number|
          break if late?(deadline)

          result = play.call(number <= @runs / 3 ? [] : variation(best.steps.filter_map(&:move)))
          best = result if result.score > best.score
        end
        best.steps
      end
    end

    def rules(team) = Player.new(team:, skill: 3, random: @random, codes: @codes)

    private

    def late?(deadline) = Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline

    def variation(moves)
      commands = moves.each_index.select { |index| moves[index].command? }
      first = commands.sample(random: @random) || 0
      after = commands.find { |index| index > first } || moves.size
      case @random.rand(3)
      when 0 then moves.first(first)
      when 1 then moves.first(first) + moves.drop(after)
      else moves.first(first) + [ Move::ANYTHING ] + moves.drop(first)
      end
    end
  end
end
