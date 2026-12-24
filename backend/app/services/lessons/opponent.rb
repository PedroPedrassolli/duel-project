module Lessons
  class Opponent
    def initialize(plays, codes)
      @plays = plays.dup
      @codes = codes
    end

    def choose(view)
      prompt = view[:prompt].merge(type: view[:prompt][:type].to_sym)
      scripted(prompt) || quiet(prompt)
    end

    def guess(prompt) = quiet(prompt)

    private

    def scripted(prompt)
      return if @plays.empty? || (prompt[:type].to_sym == :select_chain && !@plays.first.key?("ativar"))

      Move.new(@plays.first, @codes).choice(prompt).tap { @plays.shift }
    rescue Move::NotOffered, KeyError
      nil
    end

    def quiet(prompt)
      case prompt[:type].to_sym
      when :select_idlecmd, :select_battlecmd then { command: "end" }
      when :select_chain then { index: -1 }
      when :select_position then { position: 0x1 }
      else { indexes: [ 0 ], yes: false, index: 0 }
      end
    end
  end
end
