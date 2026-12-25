module Decks
  class Wish
    def initialize(choices, owner:, easy: [], extras: {})
      @choices = choices
      @owner = owner
      @easy = easy
      @copies = choices.flatten.uniq.index_with(0)
      @extras = @copies.keys.select(&:extra?).index_with { |request| extras.select { |traits, _wish| request.met_by?(traits) }.values.uniq }
      @met = {}
      forget
    end

    def add(traits, copies)
      met = met(traits)
      return if met.empty?

      met.each { |request| @copies[request] += copies }
      forget
    end

    def chance = @extras.any? ? chance_with([]) : @chance ||= chance_with([])

    def gain(traits)
      met = met(traits)
      return 0 if met.empty?

      @gains[met] ||= chance_with(met) - chance
    end

    def met(traits) = @met[traits] ||= traits.equal?(@owner) ? [] : @copies.keys.select { |request| request.met_by?(traits) }

    private

    def forget
      @chance = nil
      @gains = {}
    end

    def chance_with(more)
      @choices.map { |requests| requests.reduce(1.0) { |all, request| all * chance_of(request, more.include?(request) ? 1 : 0) } }.max || 1
    end

    def chance_of(request, more)
      return @extras[request].map(&:usual).max || 0 if request.extra?

      Needs.chance(request.amount, @copies[request] + more, search: @easy.include?(request))
    end
  end
end
