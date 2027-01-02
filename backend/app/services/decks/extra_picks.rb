module Decks
  class ExtraPicks
    LIKELY = { "Fusion" => Plan::LIKELY**2 }.freeze
    USUAL = 0.2
    VARIED = /(\d+)[^,]* different/
    DIFFERENT = /different (names|Attributes|Types|Levels)/
    VALUES = { "names" => :name, "Attributes" => :card_attribute, "Types" => :race, "Levels" => :level }.freeze

    def initialize(main)
      @main = main
      @found = {}
    end

    def possible?(target) = choices(target).any? { |requests| enough?(requests) }

    def likely?(target)
      likely = LIKELY.fetch(target.types.first, USUAL)
      choices(target).select { |requests| enough?(requests) }.any? { |requests| chance(requests.grep(Request)) >= likely }
    end

    private

    def choices(target) = varied?(target) ? target.parts.choices : []

    def varied?(target)
      values = target.materials.scan(DIFFERENT).flatten
      return true if values.empty?

      cards = @main.keys.select { |traits| target.parts.accepts?(traits) }.map(&:card)
      amount = target.link || target.materials[VARIED, 1].to_i
      values.all? { |value| cards.map(&VALUES.fetch(value)).uniq.size >= amount }
    end

    def found(request) = @found[request.key] ||= @main.select { |traits, _copies| request.met_by?(traits) }
    def chance(requests) = requests.reduce(1.0) { |all, request| all * Needs.chance(request.amount, found(request).values.sum) }

    def enough?(requests)
      requests.all? { |request| found(request).values.sum >= request.amount } && requests.map { |request| found(request) }.reduce({}, :merge).values.sum >= requests.sum(&:amount)
    end
  end
end
