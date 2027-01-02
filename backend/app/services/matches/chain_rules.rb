module Matches
  class ChainRules
    PASS = [ -1 ].pack("l<")
    ENGINE_ORDER = Duel::ResponseEncoder.encode(:sort_chain, {})
    FIRST = Duel::ResponseEncoder.encode(:select_chain, { index: 0 })
    OPTIONAL_TRIGGERS = 0x7f
    ENGINE_ORDERS = [ 0, OPTIONAL_TRIGGERS ].freeze

    Seat = Struct.new(:chain_mode, :self_chain, :choose_order, :bot, keyword_init: true)

    def initialize(seats, chain)
      @seats = seats
      @chain = chain
    end

    def answer(prompt)
      case prompt&.fetch(:type)
      when :select_chain then chain_answer(prompt)
      when :select_place then place_answer(prompt)
      when :sort_chain then ENGINE_ORDER unless seat(prompt[:player]).choose_order
      end
    end

    private

    def seat(team) = @seats.fetch(team) { Seat.new }

    def place_answer(prompt)
      return AutoPlace.pick(prompt) unless prompt[:suggested]

      prompt[:suggested].pack("C*") if seat(prompt[:player]).bot
    end

    def chain_answer(prompt)
      if prompt[:forced]
        FIRST if engine_orders?(prompt)
      elsif pass_chain?(prompt)
        PASS
      end
    end

    def engine_orders?(prompt)
      prompt[:chains].size == 1 || (ENGINE_ORDERS.include?(prompt[:spe_count].to_i) && !seat(prompt[:player]).choose_order)
    end

    def pass_chain?(prompt)
      team = prompt[:player]
      case seat(team).chain_mode
      when "always" then false
      when "never" then true
      else prompt[:chains].empty? || (!seat(team).bot && (prompt[:spe_count].to_i.zero? || skips_own_link?(team, prompt)))
      end
    end

    def skips_own_link?(team, prompt) = prompt[:spe_count] != OPTIONAL_TRIGGERS && own_link?(team)

    def own_link?(team) = @chain.last&.dig(:controller) == team && !seat(team).self_chain
  end
end
