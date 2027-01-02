module Decks
  module BuildLine
    class Full < StandardError; end

    PLACES = 5
    WAITING = SizedQueue.new(PLACES)
    TURN = Mutex.new

    def self.wait(&)
      raise Full unless WAITING.push(true, timeout: 0)

      begin
        TURN.synchronize(&)
      ensure
        WAITING.pop
      end
    end
  end
end
