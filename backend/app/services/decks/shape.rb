module Decks
  class Shape
    IDEAL = { monster: 17, core: 22, backing: 8, asked: 12, trap: 0, tribute: 0 }.freeze
    COST = { monster: 7.5, core: 25, backing: 15, asked: 15, trap: 1.3, tribute: 3.2 }.freeze
    WANTED = %i[core backing asked].freeze
    TEN = 10.0

    def initialize(theme)
      @theme = theme
      @copies = IDEAL.transform_values { 0 }
      @kinds = {}
    end

    def worth = 1

    def add(traits, copies)
      kinds(traits).each { |kind| @copies[kind] += copies }
    end

    def chance = -IDEAL.keys.sum { |kind| cost(kind) }
    def gain(traits) = kinds(traits).sum { |kind| cost(kind) - cost(kind, 1) }

    private

    def kinds(traits)
      @kinds[traits] ||= begin
        ours = @theme.ours?(traits)
        traits.monster? ? [ :monster, (:core if ours), (:asked if @theme.asked?(traits)), (:tribute if traits.tribute?) ].compact : [ (:backing if ours), (:trap if traits.trap?) ].compact
      end
    end

    def cost(kind, more = 0)
      far = @copies[kind] + more - IDEAL.fetch(kind)
      far = 0 if WANTED.include?(kind) && far.positive?
      COST.fetch(kind) * ((far / TEN)**2)
    end
  end
end
