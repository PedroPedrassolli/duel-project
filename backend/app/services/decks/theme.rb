module Decks
  class Theme
    CORE = 8
    CORE_EXTRA = 2
    ENOUGH = 18
    FULL = 24
    FAMILY = 12
    IN_BASE = 8
    CLOSEST = 800
    GROUP = 12
    SMALLEST = 6

    attr_reader :core, :era

    def initialize(seeds, stock, ready)
      @seeds = seeds
      @era = seeds.map(&:era).max
      @stock = stock
      @cards = stock.playable - seeds
      @ready = ready
      @affinity = Affinity.new(ready)
      @near = @cards.to_h { |traits| [ traits, average(seeds, traits) ] }
      @base = own_theme? ? [] : best_group
      @core = seeds + closest(own) + closest(@base)
      @points = @cards.reject { |traits| traits.era > @era && !own?(traits) }.max_by(CLOSEST) { |traits| @near[traits] + traits.quality }.to_h { |traits| [ traits, points_of(traits) ] }
    end

    def points(traits) = @points.fetch(traits) { @seeds.include?(traits) ? FULL : 0 }
    def candidates = @points.keys
    def matches?(traits) = @near.fetch(traits, 0) >= Affinity::ASKED_FOR
    def own?(traits) = @base.include?(traits) || linked?(traits)
    def family?(traits) = @seeds.include?(traits) || linked?(traits)

    def family_deck?
      return false unless @seeds.all? { |seed| seed.monster? && !seed.needs_all? }

      @stock.playable.sum { |traits| traits.monster? && !traits.extra? && family?(traits) ? @stock.copies(traits) : 0 } >= FAMILY
    end

    private

    def linked?(traits) = @seeds.any? { |seed| @affinity.linked?(seed, traits) }
    def own = @own ||= @cards.select { |traits| @seeds.any? { |seed| @affinity.theme?(seed, traits) } }
    def own_theme? = own.sum { |traits| traits.monster? && !traits.extra? ? @stock.copies(traits) : 0 } >= ENOUGH

    def best_group
      old = @cards.reject { |traits| traits.era > @era }
      known = @ready.decks_of(@seeds.map(&:name))
      groups = (known.presence || @ready.decks).map { |names| old.select { |traits| names.include?(traits.name) } }
      groups += [ :families, :race ].flat_map { |trait| groups_by(old, trait) } unless known.any? && @seeds.any?(&:monster?)
      groups.max_by { |cards| strength(cards) }
    end

    def groups_by(cards, trait)
      cards.flat_map { |traits| Array(traits.public_send(trait)).map { |value| [ value, traits ] } }.group_by(&:first).values.map { |pairs| pairs.map(&:last) }
           .select { |group| group.size >= SMALLEST }
    end

    def strength(cards)
      cards.map { |traits| ((traits.quality.clamp(0, 3) + 1) * @stock.copies(traits)) + @near[traits] }.max(GROUP).sum
    end

    def closest(cards)
      extra, main = cards.sort_by { |traits| [ -@near[traits] - traits.quality, traits.name ] }.partition(&:extra?)
      main.first(CORE) + extra.first(CORE_EXTRA)
    end

    def points_of(traits)
      [ @near[traits] + average(core, traits) + (@base.include?(traits) ? IN_BASE : 0), FULL ].min
    end

    def average(group, traits) = group.sum { |other| other.equal?(traits) ? 0 : @affinity.between(other, traits) } / group.size.to_f
  end
end
