module Bots
  class Rehearsal
    Step = Data.define(:question, :choice)
    Result = Data.define(:score, :steps)
    RUNS = 12
    GAIN = 1
    MAX_PROMPTS = 220
    MAX_MOVES = 25
    LISTS = %i[summonable spsummonable activatable cards must selectable chains].freeze

    def self.question(prompt, team)
      cards = LISTS.map { |key| prompt[key]&.map { |card| card[:controller] == team ? card[:code] : card.values_at(:controller, :location, :sequence) } }
      [ prompt[:type].to_sym, cards, prompt[:options] ]
    end

    def initialize(session:, team:, random:, codes:)
      @session = session
      @team = team
      @eager = EagerPlayer.new(random, codes)
      @passive = PassivePlayer.new(random, codes)
    end

    def best_steps(deadline:)
      results = []
      @session.rehearse do |engine, messages|
        RUNS.times do
          break if results.any? && late?(deadline)

          Duel::Arena.rewind
          results << play(engine, messages)
        end
      end
      results.max_by(&:score).steps
    end

    private

    def late?(deadline) = Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline

    def play(engine, messages)
      best = Result.new(score: score(engine), steps: [])
      steps = []
      moves = 0
      MAX_PROMPTS.times do
        prompt = Duel::MessageParser.prompt(messages.last)
        mine = prompt[:player] == @team
        if mine && prompt[:type] == :select_idlecmd
          best = [ best, Result.new(score: score(engine) - GAIN, steps: steps.dup) ].max_by(&:score)
          moves += 1
          break if moves > MAX_MOVES || @eager.moves(prompt).empty?
        end
        choice, messages = answer(engine, mine ? @eager : @passive, prompt)
        break if choice.nil? || turn_over?(messages)

        steps << Step.new(question: Rehearsal.question(prompt, @team), choice:) if mine
      end
      best
    end

    def turn_over?(messages)
      messages.any? { |message| [ Duel::MessageParser::NEW_TURN, Duel::MessageParser::WIN ].include?(message.type) }
    end

    def answer(engine, player, prompt)
      Matches::Game::BOT_TRIES.times do
        choice = player.choose(prompt)
        engine.respond(Duel::ResponseEncoder.encode(prompt[:type], choice))
        messages = engine.advance
        return [ choice, messages ] unless messages.first&.type == Duel::MessageParser::RETRY
      rescue Duel::ResponseEncoder::InvalidChoice
        next
      end
      nil
    end

    def score(engine) = TableScore.call(engine, @team)
  end
end
