module Decks
  class Theme
    ENOUGH = 15
    CENTER = 6
    CLOSE = 0.4
    HALF = 0.5
    PART = 0.25
    LOST = 0.125
    CITED = 1.5
    LINKED = 1
    RELATED = 0.7
    ASKED = 0.7
    ALLY = 0.5
    GROUP = 0.3
    HELPS = 0.4
    BORROWED = 0.5
    GOOD = 1.5
    PLENTY = 20.0
    PLENTY_OF_MATES = 40.0
    SAME_RACE = 0.15
    MOST_GROUPS = 4
    TRIBE = 3

    def self.options(seeds, stock, ready)
      theme = new(seeds, stock)
      return [ theme ] if theme.enough?

      Groups.new(seeds, theme, stock, ready).best(MOST_GROUPS).map { |group| new(seeds, stock, group) }.presence || [ theme ]
    end

    def self.intent(seeds)
      return seeds if seeds.one?

      seeds.reject { |traits, _copies| anywhere?(traits) }.presence || seeds.select { |traits, _copies| traits.monster? }
    end

    def self.anywhere?(traits) = Staples.points.key?(traits.name) || (traits.fusion_spell? && traits.fuses.names.empty?)

    def initialize(seeds, stock, group = Group.none)
      @seeds = self.class.intent(seeds)
      @stock = stock
      @group = group
      @shares = (stock.playable | seeds.keys).index_with { |traits| share(traits) }
      @follows = {}
      @kinship = {}
    end

    def enough? = usual(ENOUGH).positive? && usual(ENOUGH) >= CLOSE * whole
    def candidates = @stock.playable
    def follows(traits) = @follows[traits] ||= [ linked(traits), @group.include?(traits) ? GROUP * @group.closeness : 0, kin(traits) ].max
    def heart?(traits) = @seeds.sum { |seed, copies| link(seed, traits) >= LINKED ? copies : 0 } >= half
    def family?(traits) = @seeds.sum { |seed, copies| codes(seed).map { |code| Traits.family_of(code) }.intersect?(traits.families) ? copies : 0 } >= half
    def ours?(traits) = follows(traits) >= LINKED || family?(traits)
    def families
      @families ||= @seeds.flat_map { |seed, copies| codes(seed).map { |code| [ code, copies ] } }.group_by(&:first)
                          .select { |_code, pairs| pairs.sum(&:last) >= PART * @seeds.values.sum }.keys
    end

    def asked?(traits) = wanted?(traits) || (tribe? && kind.include?(traits))

    def kinship(traits) = @kinship[traits] ||= ours?(traits) ? 1 : [ nearness(traits), companionship(traits), closeness(traits) ].max
    def richness = @richness ||= (fullness + (copies(good_mates) / PLENTY_OF_MATES)).clamp(0, 1)
    def leaders = @leaders ||= @seeds.select { |seed, _copies| seed.monster? }.presence || monsters_of_plan.index_with { |traits| @stock.copies(traits) }
    def matches?(traits) = !@seeds.key?(traits) && (follows(traits).positive? || asked?(traits))
    def bases = @bases ||= candidates.select { |extra| extra.extra? && @seeds.keys.any? { |seed| !seed.extra? && seed.needs_all? && seed.names?(extra) } }
    def central?(traits) = center.include?(traits.name)
    def pull(traits) = [ follows(traits), asked?(traits) ? ASKED : 0 ].max

    private

    def archetypes = @archetypes ||= Archetypes.played(@seeds.keys.map(&:name), families, candidates.map { |card| card.card.era }.uniq, races: @seeds.keys.filter_map(&:race).uniq)
    def center = @center ||= Archetypes.cards(archetypes)
    def of_archetype_race?(traits) = traits.monster? && archetypes.any? { |archetype| archetype["raca"] == traits.race }
    def linked(traits) = [ (@shares.fetch(traits) + own(traits)) / whole, CITED ].min.clamp((chosen?(traits) ? LINKED : 0)..)

    def chosen?(traits) = @seeds.keys.any?(&:scale) && families.intersect?(traits.codes)
    def own(traits) = CITED * @seeds.fetch(traits, 0) / everyone
    def everyone = [ @seeds.values.sum, 1 ].max.to_f
    def half = @seeds.any? ? HALF * @seeds.values.sum : Float::INFINITY

    def copies(cards) = cards.sum { |traits| @stock.copies(traits) }
    def fullness = (copies(main_monsters.select { |traits| ours?(traits) }) / PLENTY)**2
    def good_mates = main_monsters.select { |traits| !ours?(traits) && kinship(traits) >= HALF && Strength.of(traits) >= GOOD }
    def main_monsters = @main_monsters ||= candidates.select { |traits| traits.monster? && !traits.extra? }

    def monsters_of_plan
      main_monsters.select { |traits| family?(traits) }.presence || main_monsters.select { |traits| ours?(traits) }
    end

    def nearness(traits) = ([ linked(traits), traits.asks_for_kind? ? kin(traits) : 0 ].max / ALLY).clamp(0, 1)
    def wanted?(traits) = @seeds.keys.any? { |seed| seed.scale.nil? && seed.wants?(traits) }
    def tribe? = families.empty? && @seeds.keys.count(&:monster?) >= TRIBE
    def closeness(traits) = wanted?(traits) || kind.include?(traits) ? (traits.archetypal? ? BORROWED : 1) : 0
    def companionship(traits) = @group.include?(traits) ? @group.closeness * (leaders.any? ? BORROWED : 1) : 0
    def kind = @kind ||= Kind.new(leaders.keys)
    def whole = @whole ||= @seeds.size > 1 && usual(1).positive? ? most_linked : LINKED

    def most_linked
      share = [ usual(CENTER), usual(1) ].find(&:positive?)
      share < LOST ? PART : share
    end

    def usual(copies)
      @ranked ||= @shares.select { |traits, _share| traits.monster? && !traits.extra? }.flat_map { |traits, share| [ share ] * @stock.copies(traits) }.max(ENOUGH)
      @ranked.fetch(copies - 1, 0)
    end

    def share(traits) = @seeds.sum { |seed, copies| seed == traits ? 0 : copies * link(seed, traits) } / everyone

    def link(seed, traits)
      return CITED if seed.names?(traits) || traits.names?(seed)
      return LINKED if family(seed).intersect?(traits.codes) || together?(seed, traits) || central?(traits) || of_archetype_race?(traits)
      return seed.scale ? ALLY : LINKED if seed.cites?(traits) || helps_family?(seed, traits)

      [ family(seed).map { |code| Traits.family_of(code) }.intersect?(traits.families) ? RELATED : 0, seed.scale && seed.wants?(traits) ? asked(seed) : 0 ].max
    end

    def family(seed) = (@family ||= {})[seed] ||= codes(seed) & families
    def codes(seed) = (@codes ||= {})[seed] ||= seed.monster? ? seed.codes : seed.codes | codes_of_monsters(seed)

    def codes_of_monsters(seed)
      monsters = @stock.playable.select(&:monster?)
      named = monsters.select { |traits| seed.names?(traits) }.flat_map(&:codes)
      named | monsters.select { |traits| seed.codes.intersect?(traits.codes) }.map(&:codes).reduce([]) { |shared, codes| shared.empty? ? codes : shared & codes }
    end
    def asked(seed) = seed.codes.any? ? HELPS : ASKED

    def together?(seed, traits)
      (@fusions ||= {})[seed] ||= @stock.playable.select(&:extra?).map(&:parts).select { |materials| materials.cites?(seed) }
      @fusions[seed].any? { |materials| materials.names?(traits) }
    end

    def helps_family?(seed, traits)
      (@kin ||= {})[seed] ||= @stock.playable.select { |other| family(seed).intersect?(other.codes) }.to_set { |other| other.name.downcase }
      @kin[seed].intersect?(traits.quoted_keys)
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
