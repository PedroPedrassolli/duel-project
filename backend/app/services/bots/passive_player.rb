module Bots
  class PassivePlayer < RandomPlayer
    def select_chain(prompt) = prompt[:forced] ? super : { index: -1 }
    def select_effectyn(_prompt) = { yes: false }
  end
end
