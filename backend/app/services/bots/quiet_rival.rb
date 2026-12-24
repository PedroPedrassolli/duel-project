module Bots
  class QuietRival < RandomPlayer
    def initialize(rules:, random:, codes:)
      super(random, codes)
      @rules = rules
    end

    def choose(view)
      return @rules.choose(view) if %i[select_battlecmd select_card].include?(view[:prompt][:type])

      super(view[:prompt])
    end

    def select_idlecmd(prompt)
      stranger = prompt[:summonable].index { |card| card[:code] == Duel::Engine::STRANGER }
      return { command: "summon", index: stranger } if stranger
      return { command: "battle" } if prompt[:to_bp]
      return { command: "end" } if prompt[:to_ep]

      super
    end

    def select_chain(prompt) = prompt[:forced] ? super : { index: -1 }
    def select_effectyn(_prompt) = { yes: false }
  end
end
