module Bots
  class TrialPlayer < RandomPlayer
    STOP = 0.06

    def initialize(rules:, daring:, random:, codes:)
      super(random, codes)
      @rules = rules
      @daring = daring
    end

    def choose(view)
      prompt = view[:prompt]
      type = prompt[:type]
      return @rules.choose(view) if type == :select_battlecmd || @random.rand >= @daring || @rules.may_stop_own_attack?(view)

      public_send(type, prompt)
    end

    def select_idlecmd(prompt)
      moves = IDLE.flat_map { |key, command| prompt[key].each_index.map { |index| { command:, index: } } }
      moves.reject! { |move| move[:command] == "sset" && !@rules.ambush?(prompt[:ssetable][move[:index]][:code]) }
      return moves.sample(random: @random) if moves.any? && @random.rand > STOP
      return { command: "battle" } if prompt[:to_bp]

      prompt[:to_ep] ? { command: "end" } : moves.sample(random: @random)
    end

    def select_chain(prompt)
      chains = prompt[:chains]
      return { index: -1 } if chains.empty? || (!prompt[:forced] && @random.rand < 0.2)

      { index: @random.rand(chains.size) }
    end

    def select_effectyn(_prompt) = { yes: @random.rand < 0.9 }
    def select_yesno(_prompt) = { yes: @random.rand < 0.85 }
  end
end
