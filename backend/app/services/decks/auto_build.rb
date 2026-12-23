module Decks
  class AutoBuild
    SIZE = 40
    TARGETS = { "Monster" => 21, "Spell" => 13, "Trap" => 6 }.freeze
    STAPLES = { "Monster" => 1, "Spell" => 6, "Trap" => 3 }.freeze
    STAPLE_SHARE = 0.08
    HIGH_LEVELS = 4
    CORE = 8
    MIN_THEME = 5
    IN_ANCHOR = 8
    LIMITS = { "forbidden" => 0, "limited" => 1, "semi_limited" => 2 }.freeze
    LONELY = 10

    def initialize(user, rows)
      @user = user
      @ready = ReadyDecks.for(user)
      @affinity = Affinity.new(@ready)
      @given = rows
    end

    def rows
      main = pick_main(core)
      main = pick_main(main.keys)
      extra = pick_extra(main)
      main.merge(extra).map { |traits, copies| { card_id: traits.card.id, section: traits.section, quantity: copies, destiny: destiny.include?(traits.card.id) } }
    end

    def core
      @core ||= begin
        near = (pool - seeds.keys).select { |traits| close_to_seeds(traits) >= Affinity::ASKED_FOR }
                                  .sort_by { |traits| [ -close_to_seeds(traits) - traits.quality, traits.name ] }
        extra, main = near.partition(&:extra?)
        seeds.keys + (anchor.any? ? anchor.max_by(CORE, &:quality) : main.first(CORE) + extra.first(2))
      end
    end

    def anchor
      @anchor ||= if own_theme? then []
      else
        names = @ready.best_for(seeds.keys.map(&:name), among: pool.to_h { |traits| [ traits.name, traits.quality.clamp(0, 3) + 1 ] })
        pool.select { |traits| names.include?(traits.name) && !seeds.key?(traits) }
      end
    end

    def own_theme?
      return true if (pool - seeds.keys).count { |traits| seeds.keys.any? { |seed| @affinity.related?(seed, traits) } } >= MIN_THEME

      seeds.keys.any?(&:monster?) && seeds.keys.none? { |seed| @ready.share(seed.name).positive? }
    end

    def seeds = @seeds ||= @given.to_h { |row| [ by_id.fetch(row[:card_id]), row[:quantity] ] }

    def theme(traits) = (@theme ||= {})[traits] ||= close_to_seeds(traits) + average(core, traits) + (anchor.include?(traits) ? IN_ANCHOR : 0)

    private

    def destiny = @destiny ||= @given.select { |row| row[:destiny] }.pluck(:card_id)
    def close_to_seeds(traits) = (@close ||= {})[traits] ||= average(seeds.keys, traits)
    def average(group, traits) = group.sum { |other| other == traits ? 0 : @affinity.between(other, traits) } / group.size.to_f

    def score(traits, around) = theme(traits) + traits.quality + (20 * @ready.share(traits.name)) - (lonely?(traits, around) ? LONELY : 0)

    def lonely?(traits, around)
      return true if traits.fusion_spell? && around.none?(&:needs_fusion_spell?) && core.none?(&:needs_fusion_spell?)

      traits.quoted.any? && around.none? { |other| other != traits && traits.mentions?(other) }
    end

    def newer?(traits)
      @era ||= seeds.keys.map { |seed| Card::ERAS.index(seed.card.era) }.max
      Card::ERAS.index(traits.card.era) > @era
    end

    def staples
      @staples ||= pool.reject { |traits| traits.extra? || newer?(traits) || traits.fusion_spell? || @ready.share(traits.name) < STAPLE_SHARE }
                       .sort_by { |traits| [ -@ready.share(traits.name), traits.name ] }.group_by { |traits| traits.card.card_type }
    end

    def pick_main(around)
      picked = seeds.reject { |traits, _copies| traits.extra? }
      STAPLES.each { |type, target| fill(picked, staples.fetch(type, []), count(picked, type) + target) { count(picked, type) } }
      candidates = pool.reject(&:extra?).reject { |traits| newer?(traits) && theme(traits) < Affinity::FAMILY }.sort_by { |traits| [ -score(traits, around), traits.name ] }
      TARGETS.each { |type, target| fill(picked, candidates.select { |traits| traits.card.card_type == type }, target) { count(picked, type) } }
      fill(picked, candidates, SIZE) { picked.values.sum }
      picked
    end

    def count(picked, type) = picked.sum { |traits, copies| traits.card.card_type == type ? copies : 0 }

    def fill(picked, candidates, target)
      candidates.each do |traits|
        room = [ target - yield, SIZE - picked.values.sum ].min
        break if room <= 0
        room = [ room, HIGH_LEVELS - picked.sum { |other, copies| other.high_level? ? copies : 0 } ].min if traits.high_level?
        copies = [ room, copies_of(traits) - picked.fetch(traits, 0) ].min
        picked[traits] = picked.fetch(traits, 0) + copies if copies.positive?
      end
    end

    def pick_extra(main)
      picks = ExtraPicks.new(main)
      picked = seeds.select { |traits, _copies| traits.extra? }
      candidates = pool.select(&:extra?).reject { |traits| picked.key?(traits) }.select { |traits| picks.possible?(traits) }
      candidates.sort_by { |traits| [ -theme(traits) - traits.quality, traits.name ] }.each do |traits|
        room = Validator::SIZES["extra"].max - picked.values.sum
        break if room <= 0

        picked[traits] = 1
      end
      picked
    end

    def copies_of(traits) = [ @owned.fetch(traits.card.id), LIMITS.fetch(@banlist[traits.card.id], Validator::MAX_COPIES) ].min

    def pool
      @pool ||= begin
        @owned = @user.collection_cards.pluck(:card_id, :quantity).to_h
        cards = Card.shown_to(@user).where(id: @owned.keys).to_a
        @banlist = BanlistEntry.joins(:banlist).where(banlists: { name: Catalog::Importer::DEFAULT_BANLIST }).pluck(:card_id, :status).to_h
        Traits.of(cards).reject { |traits| copies_of(traits).zero? }
      end
    end

    def by_id = @by_id ||= pool.index_by { |traits| traits.card.id }
  end
end
