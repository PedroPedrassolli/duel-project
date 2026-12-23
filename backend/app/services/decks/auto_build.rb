module Decks
  class AutoBuild
    class Refused < StandardError; end

    SIZE = 40
    TARGETS = { "Monster" => 22, "Spell" => 12, "Trap" => 6 }.freeze
    STAPLES = { "Monster" => 2, "Spell" => 8, "Trap" => 4 }.freeze
    STAPLE_SHARE = 0.05
    TRIBUTES = 4
    QUALITY = 1.5
    POPULARITY = 20
    ALONE = 10

    def initialize(user, rows)
      @given = rows
      @stock = Stock.new(user)
      @ready = ReadyDecks.for(user)
    end

    def call = { cards: rows }

    def rows
      main = pick_main(theme.core)
      main = pick_main(main.keys)
      main.merge(pick_extra(main)).map do |traits, copies|
        { card_id: traits.card.id, section: traits.section, quantity: copies, destiny: destiny.include?(traits.card.id) }
      end
    end

    def core = theme.core

    private

    def seeds
      @seeds ||= @given.to_h do |row|
        [ @stock.find(row[:card_id]) || raise(Refused, "Escolha cartas que você tem."), row[:quantity] ]
      end.presence || raise(Refused, "Escolha uma carta para montar o deck em volta dela.")
    end

    def theme = @theme ||= Theme.new(seeds.keys, @stock.playable, @ready)
    def destiny = @destiny ||= @given.select { |row| row[:destiny] }.pluck(:card_id)

    def pick_main(around)
      picked = seeds.reject { |traits, _copies| traits.extra? }
      fill(picked, partners, SIZE) { picked.values.sum }
      STAPLES.each { |kind, amount| fill(picked, staples(around).select { |traits| traits.kind == kind }, count(picked, kind) + amount) { count(picked, kind) } }
      best = candidates.sort_by { |traits| [ -score(traits, around), traits.name ] }
      TARGETS.each { |kind, amount| fill(picked, best.select { |traits| traits.kind == kind }, amount) { count(picked, kind) } }
      fill(picked, best, SIZE) { picked.values.sum }
      picked
    end

    def partners
      @partners ||= begin
        needed = @stock.playable.reject(&:extra?).select { |traits| seeds.keys.any? { |seed| seed.partner?(traits) } }
        spells = seeds.keys.any?(&:needs_fusion_spell?) ? @stock.playable.select(&:fusion_spell?).max_by(1) { |traits| theme.points(traits) + @ready.share(traits.name) } : []
        (needed + spells).uniq.sort_by(&:name)
      end
    end

    def candidates
      @candidates ||= theme.candidates.reject { |traits| traits.extra? || (newer?(traits) && theme.points(traits) < Affinity::FAMILY) }
    end

    def staples(around)
      popular = @stock.playable.select { |traits| @ready.share(traits.name) >= STAPLE_SHARE && !traits.extra? && !newer?(traits) }
      popular.reject { |traits| alone?(traits, around) }.sort_by { |traits| [ -@ready.share(traits.name), traits.name ] }
    end

    def score(traits, around)
      theme.points(traits) + (QUALITY * traits.quality) + (POPULARITY * @ready.share(traits.name)) - (alone?(traits, around) ? ALONE : 0)
    end

    def alone?(traits, around)
      others = around - [ traits ]
      return others.none?(&:needs_fusion_spell?) if traits.fusion_spell?
      return others.none?(&:field?) if traits.card.text.to_s.include?("Field Spell") && !traits.field?
      return others.none? { |other| traits.mentions?(other) } if traits.quoted.any?

      !traits.monster? && (traits.races + traits.attributes).any? && others.none? { |other| traits.asks_for?(other) }
    end

    def newer?(traits) = Card::ERAS.index(traits.card.era) > era
    def era = @era ||= seeds.keys.map { |seed| Card::ERAS.index(seed.card.era) }.max
    def count(picked, kind) = picked.sum { |traits, copies| traits.kind == kind ? copies : 0 }

    def fill(picked, cards, amount)
      cards.each do |traits|
        room = [ amount - yield, SIZE - picked.values.sum ].min
        break if room <= 0

        room = [ room, TRIBUTES - picked.sum { |other, copies| other.tribute? ? copies : 0 } ].min if traits.tribute?
        copies = [ room, @stock.copies(traits) - picked.fetch(traits, 0) ].min
        picked[traits] = picked.fetch(traits, 0) + copies if copies.positive?
      end
    end

    def pick_extra(main)
      picks = ExtraPicks.new(main)
      picked = seeds.select { |traits, _copies| traits.extra? }
      possible = theme.candidates.select { |traits| traits.extra? && picks.possible?(traits) }
      best = possible.sort_by { |traits| [ -theme.points(traits) - traits.quality, traits.name ] }
      best.first([ Validator::SIZES["extra"].max - picked.values.sum, 0 ].max).each { |traits| picked[traits] = 1 }
      picked
    end
  end
end
