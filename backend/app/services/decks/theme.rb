module Decks
  class Theme
    ENOUGH = 15
    CENTER = 6
    CLOSE = 0.4
    HALF = 0.5
    PART = 0.25
    CITED = 1.5
    LINKED = 1
    RELATED = 0.7
    ASKED = 0.7
    ALLY = 0.5
    GROUP = 0.3
    HELPS = 0.4
    SAME_RACE = 0.15
    MOST_GROUPS = 4

    def self.options(seeds, stock, ready)
      theme = new(seeds, stock)
      return [ theme ] if theme.enough?

      Groups.new(seeds, theme, stock, ready).best(MOST_GROUPS).map { |group| new(seeds, stock, group) }.presence || [ theme ]
    end

    def initialize(seeds, stock, group = Group.none)
      @seeds = seeds
      @stock = stock
      @group = group
      @shares = (stock.playable | seeds.keys).index_with { |traits| share(traits) }
      @follows = {}
    end

    def enough? = usual(ENOUGH).positive? && usual(ENOUGH) >= CLOSE * whole
    def candidates = @stock.playable
    def follows(traits) = @follows[traits] ||= [ linked(traits), @group.include?(traits) ? GROUP * @group.closeness : 0, kin(traits) ].max
    def heart?(traits) = @seeds.sum { |seed, copies| link(seed, traits) >= LINKED ? copies : 0 } >= HALF * @seeds.values.sum
    def family?(traits) = @seeds.sum { |seed, copies| seed.related?(traits) ? copies : 0 } >= HALF * @seeds.values.sum
    def families
      @families ||= @seeds.flat_map { |seed, copies| seed.codes.map { |code| [ code, copies ] } }.group_by(&:first)
                          .select { |_code, pairs| pairs.sum(&:last) >= PART * @seeds.values.sum }.keys
    end

    def matches?(traits) = !@seeds.key?(traits) && follows(traits).positive?

    private

    def linked(traits) = [ (@shares.fetch(traits) + own(traits)) / whole, CITED ].min.clamp((chosen?(traits) ? LINKED : 0)..)

    def chosen?(traits) = @seeds.keys.any?(&:scale) && families.intersect?(traits.codes)
    def own(traits) = CITED * @seeds.fetch(traits, 0) / @seeds.values.sum.to_f
    def whole = @whole ||= (@seeds.size > 1 && [ usual(CENTER), usual(1) ].find(&:positive?)) || LINKED

    def usual(copies)
      @ranked ||= @shares.select { |traits, _share| traits.monster? && !traits.extra? }.flat_map { |traits, share| [ share ] * @stock.copies(traits) }.max(ENOUGH)
      @ranked.fetch(copies - 1, 0)
    end

    def share(traits) = @seeds.sum { |seed, copies| seed == traits ? 0 : copies * link(seed, traits) } / @seeds.values.sum.to_f

    def link(seed, traits)
      return CITED if seed.names?(traits) || traits.names?(seed)
      return LINKED if seed.same_family?(traits) || together?(seed, traits)
      return seed.scale ? ALLY : LINKED if seed.cites?(traits)

      [ seed.related?(traits) ? RELATED : 0, seed.wants?(traits) ? asked(seed) : 0 ].max
    end

    def asked(seed) = seed.scale && seed.codes.any? ? HELPS : ASKED

    def together?(seed, traits)
      (@fusions ||= {})[seed] ||= @stock.playable.select(&:extra?).map { |extra| Materials.new(extra) }.select { |materials| materials.cites?(seed) }
      @fusions[seed].any? { |materials| materials.names?(traits) }
    end

    def kin(traits)
      return HELPS * portion { |seed| traits.wants?(seed) } if traits.asks_for_kind?

      traits.monster? ? SAME_RACE * portion { |seed| seed.race == traits.race } : 0
    end

    def portion(&)
      monsters = @seeds.select { |seed, _copies| seed.monster? }
      monsters.empty? ? 0 : monsters.sum { |seed, copies| yield(seed) ? copies : 0 } / monsters.values.sum.to_f
    end
  end
end
