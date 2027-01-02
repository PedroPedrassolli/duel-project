module Bots
  class Move
    COMMANDS = { "summon" => :summonable, "spsummon" => :spsummonable, "reposition" => :repositionable, "mset" => :msetable,
                 "sset" => :ssetable, "activate" => :activatable }.freeze
    ASKING = %i[select_idlecmd select_battlecmd].freeze

    attr_reader :type

    def self.command?(prompt) = ASKING.include?(prompt[:type].to_sym)

    def initialize(prompt, choice, team)
      @type = prompt[:type].to_sym
      @team = team
      @choice = choice
      @cards = chosen(prompt).map { |card| name(card) }
    end

    def command? = ASKING.include?(type)

    def in(prompt)
      return if prompt[:type].to_sym != type
      return @choice if @cards.empty?
      return if type == :select_card && !@cards.size.between?(prompt[:min], prompt[:max])

      list = list(prompt)
      taken = []
      @cards.each { |wanted| taken << (list.each_index.find { |index| taken.exclude?(index) && name(list[index]) == wanted } || return) }
      @choice.key?(:indexes) ? { indexes: taken } : @choice.merge(index: taken.first)
    end

    private

    def chosen(prompt)
      cards = list(prompt)
      indexes = @choice[:indexes] || [ @choice[:index] ].compact.reject(&:negative?)
      cards ? cards.values_at(*indexes) : []
    end

    def list(prompt)
      case type
      when :select_idlecmd then prompt[COMMANDS[@choice[:command]]]
      when :select_chain then prompt[:chains]
      when :select_card, :select_tribute, :select_sum then prompt[:cards]
      when :select_unselect_card then prompt[:selectable] + prompt[:unselectable]
      when :select_option, :announce_number then prompt[:options]
      end
    end

    def name(card)
      return card unless card.is_a?(Hash)

      card[:controller] == @team ? card.values_at(:code, :location, :description) : card.values_at(:controller, :location, :sequence)
    end

    ANYTHING = new({ type: :select_idlecmd }, { command: "end" }, 0)
  end
end
