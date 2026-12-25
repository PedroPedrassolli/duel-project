module Decks
  class Composition
    SIZE = AutoBuild::SIZE
    ROOMS = { card?: SIZE, monster?: 22, support?: 18, ritual_monster?: 6, tuner?: 8, tribute?: 4, field?: 3, equip?: 3, trap?: 11 }.freeze
    MORE_MONSTERS = ROOMS.merge(monster?: 26).freeze
    ANYTHING = ROOMS.slice(:card?).freeze
    MOST_TRIBUTES = 9
    SUMMONERS = 5
    USEFUL = 0
    FUSION_SPELLS = 2
    POOL = 90
    ROUNDS = 4

    attr_reader :theme

    def initialize(seeds, theme, stock, ready)
      @seeds = seeds
      @theme = theme
      @stock = stock
      @ready = ready
      @points = Points.new(theme)
      @kinds = Hash.new { |kinds, traits| kinds[traits] = ROOMS.keys.select { |kind| traits.public_send(kind) } }
      compose
    end

    def total = @main.total
    def cards = @cards ||= @main.deck.merge(extra)

    private

    def compose
      @main = Combination.new((fixed.keys + pool).uniq.index_with { |traits| @points.of(traits) })
      @left_out = []
      fixed.each { |traits, copies| @main.add(traits, copies) }
      fill
      while (useless = stuck).any?
        @left_out += useless
        useless.each { |traits| @main.add(traits, -@main.deck[traits]) }
        fill
      end
      @left_out = []
      complete(ANYTHING, worth: -Float::INFINITY)
    end

    def fill
      complete(ROOMS)
      ROUNDS.times { break unless improve }
      complete(MORE_MONSTERS)
      complete(ANYTHING, worth: -Float::INFINITY)
    end

    def stuck
      fusions = extra.keys.select { |traits| traits.type?("Fusion") }
      (@main.deck.keys - @seeds.keys - partners.to_a).select do |traits|
        traits.fusion_spell? ? fusions.none? { |fusion| traits.fuses?(fusion) } : traits.stuck?(@main.deck.keys - [ traits ])
      end
    end

    def fixed
      @fixed ||= @seeds.reject { |traits, _copies| traits.extra? }.tap do |fixed|
        partners.to_a.index_with(Validator::MAX_COPIES).merge(fusion_spells.index_with(FUSION_SPELLS)).each do |traits, most|
          copies = [ [ @stock.copies(traits), most ].min - fixed.fetch(traits, 0), SIZE - fixed.values.sum ].min
          fixed[traits] = fixed.fetch(traits, 0) + copies if copies.positive?
        end
      end
    end

    def partners = @partners ||= Partners.new(@seeds.keys, allowed, @ready, @points)
    def allowed = @allowed ||= @theme.candidates.reject { |traits| @seeds.keys.any? { |seed| traits.forbids?(seed) } }

    def fusion_spells
      family = allowed.select { |traits| @theme.follows(traits) >= Theme::LINKED && traits.monster? && !traits.extra? }
      fusions = @theme.candidates.select { |traits| traits.needs_fusion_spell? && (@seeds.key?(traits) || (@theme.heart?(traits) && Materials.new(traits).in?(family))) }
      partners.fusion_spells(fusions).first(1)
    end

    def pool
      @pool ||= allowed.reject { |traits| traits.extra? || traits.fusion_spell? || traits.missing?(@theme.candidates) }.partition(&:monster?)
                       .flat_map { |cards| cards.max_by(POOL) { |traits| [ @points.of(traits), traits.name ] } }
    end

    def complete(rooms, worth: USEFUL)
      loop do
        free = free_copies(rooms)
        traits = @main.best(free.keys, worth:) || break
        @main.add(traits, [ free[traits], Validator::MAX_COPIES ].min)
      end
    end

    def free_copies(rooms)
      used = rooms.keys.index_with { |kind| @main.deck.sum { |traits, copies| @kinds[traits].include?(kind) ? copies : 0 } }
      (pool - @left_out).index_with { |traits| [ spare(traits), *(@kinds[traits] & rooms.keys).map { |kind| most(kind, traits, rooms) - used[kind] } ].min }
          .select { |_traits, copies| copies.positive? }
    end

    def most(kind, traits, rooms) = kind == :tribute? && summoners(traits) >= SUMMONERS ? MOST_TRIBUTES : rooms[kind]
    def summoners(traits) = @main.deck.sum { |other, copies| other != traits && other.summons?(traits) ? copies : 0 }
    def spare(traits) = @stock.copies(traits) - @main.deck.fetch(traits, 0)

    def improve
      before = @main.deck.dup
      before.each do |traits, copies|
        added = copies - fixed.fetch(traits, 0)
        next unless added.positive?

        @main.add(traits, -added)
        complete(ROOMS)
      end
      before != @main.deck
    end

    def extra
      picks = ExtraPicks.new(@main.deck)
      picked = @seeds.select { |traits, _copies| traits.extra? }
      room = [ Validator::SIZES["extra"].max - picked.values.sum, 0 ].max
      possible = @theme.candidates.select { |traits| traits.extra? && !picked.key?(traits) && picks.possible?(traits) }
      picked.merge(possible.max_by(room) { |traits| [ @points.of(traits), traits.name ] }.index_with(1))
    end
  end
end
