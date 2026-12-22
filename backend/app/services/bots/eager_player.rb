module Bots
  class EagerPlayer < RandomPlayer
    MOVES = { spsummonable: "spsummon", activatable: "activate", summonable: "summon" }.freeze

    def moves(prompt) = MOVES.flat_map { |key, command| prompt[key].each_index.map { |index| { command:, index: } } }

    def select_idlecmd(prompt) = moves(prompt).sample(random: @random)

    def select_chain(prompt)
      chains = prompt[:chains]
      return { index: -1 } if chains.empty? || (!prompt[:forced] && @random.rand < 0.1)

      { index: @random.rand(chains.size) }
    end

    def select_effectyn(_prompt) = { yes: @random.rand < 0.95 }
    def select_yesno(_prompt) = { yes: @random.rand < 0.9 }
  end
end
