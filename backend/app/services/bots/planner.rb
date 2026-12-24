module Bots
  class Planner < Player
    SECONDS_PER_TURN = 3
    MAX_PLANS = 4
    RUNS = { 1 => 12, 2 => 12, 3 => 40 }.freeze

    def initialize(session:, **options)
      super(**options)
      @rehearsal = Rehearsal.new(session:, runs: RUNS.fetch(options[:skill]), **options.slice(:team, :random, :codes))
      @steps = []
    end

    def choose(view)
      new_turn(view[:turn])
      (planned_choice(view) if view[:turn_team] == @team) || super
    end

    private

    def new_turn(turn)
      return if turn == @turn

      super
      @steps = []
      @plans = 0
      @deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + SECONDS_PER_TURN
    end

    def planned_choice(view)
      prompt = view[:prompt]
      choice = next_step(prompt)
      return choice if choice || !Move.command?(prompt) || @plans >= MAX_PLANS

      @plans += 1
      @steps = rehearse(view)
      next_step(prompt)
    end

    def next_step(prompt)
      question = Rehearsal.question(prompt, @team)
      index = @steps.index { |step| step.question == question }
      return unless index

      step = @steps[index]
      @steps = @steps.drop(index + 1)
      step.choice
    end

    def rehearse(view)
      @rehearsal.best_steps(@steps, deadline: @deadline, turn: view[:turn], phase: view[:phase])
    rescue StandardError => error
      Rails.logger.error("O ensaio do computador falhou: #{error.class}: #{error.message}")
      []
    end
  end
end
