module Bots
  class Planner < Player
    SECONDS_PER_TURN = 3
    MAX_PLANS = 4

    def initialize(session:, **options)
      super(**options)
      @rehearsal = Rehearsal.new(session:, **options.slice(:team, :random, :codes))
      @steps = []
    end

    def choose(view)
      new_turn(view[:turn])
      return super unless view[:turn_team] == @team && view[:phase] == "main1" && !@planned

      planned_choice(view[:prompt]) || super
    end

    private

    def new_turn(turn)
      return if turn == @turn

      super
      @steps = []
      @plans = 0
      @planned = false
      @deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + SECONDS_PER_TURN
    end

    def planned_choice(prompt)
      choice = next_step(prompt)
      return choice if choice || prompt[:type].to_sym != :select_idlecmd

      @plans += 1
      @steps = @plans > MAX_PLANS ? [] : rehearse
      next_step(prompt).tap { |found| @planned = found.nil? }
    end

    def next_step(prompt)
      question = Rehearsal.question(prompt, @team)
      index = @steps.index { |step| step.question == question }
      return unless index

      step = @steps[index]
      @steps = @steps.drop(index + 1)
      step.choice
    end

    def rehearse
      @rehearsal.best_steps(deadline: @deadline)
    rescue StandardError => error
      Rails.logger.error("O ensaio do computador falhou: #{error.class}: #{error.message}")
      []
    end

    def select_idlecmd(prompt)
      @actions += 1
      return end_main(prompt) if @actions > MAX_ACTIONS

      first_monster(prompt) || set_spell_or_trap(prompt) || reposition(prompt) || end_main(prompt)
    end

    def first_monster(prompt) = (normal_summon(prompt) || set_monster(prompt) if monsters(mine).empty?)
  end
end
