module Decks
  class Scale
    LOWEST_HIGH = 5
    ONLY = /You cannot (?:Pendulum|Special) Summon(?: monsters)?, except ([^.]*)/
    TERM = /"([^"]+)"|\b(#{CardFilter::ATTRIBUTES.join("|")})\b/
    UNLESS = /Unless you have an? [^,]* in your other Pendulum Zone/
    RAISED = /[^.]*this card's Pendulum Scale become (\d+)/

    Value = Data.define(:number, :company)

    attr_reader :values, :only

    def self.low?(number) = number < LOWEST_HIGH

    def initialize(card)
      @number = card.scale
      text = card.pendulum_text.to_s
      @only = text[ONLY, 1].to_s.scan(TERM).flatten.compact
      @values = [ Value.new(card.scale, Traits.quoted(text[UNLESS].to_s)) ]
      text.match(RAISED) { |raised| @values << Value.new(raised[1].to_i, Traits.quoted(raised[0].split(", except").first)) }
    end

    def low? = self.class.low?(@number)
  end
end
