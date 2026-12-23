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
    WORTH = 2
    FEWEST_MONSTERS = 18
    MOST_MONSTERS = 27
    HELPED = 4

    def initialize(user, rows)
      @user = user
      @given = rows
      @stock = Stock.new(user)
      @ready = ReadyDecks.for(user)
    end

    def call = { cards: rows, **BuildReport.new(@user, seeds: seeds.keys, picked:, theme:).to_h }

    def rows
      picked.map do |traits, copies|
        { card_id: traits.card.id, section: traits.section, quantity: copies, destiny: destiny.include?(traits.card.id) }
      end
    end

    private

    def seeds
      @seeds ||= @given.to_h do |row|
        traits = @stock.find(row[:card_id]) || raise(Refused, "Escolha cartas que você tem.")
        [ traits, row[:quantity].clamp(1, [ @stock.copies(traits), 1 ].max) ]
      end.presence || raise(Refused, "Escolha uma carta para montar o deck em volta dela.")
    end

    def picked
      @picked ||= begin
        main = pick_main(theme.core, partners)
        main = pick_main(main.keys, partners + (fusion_ready?(main) ? fusion_spells : []))
        main.merge(pick_extra(main))
      end
    end

    def theme = @theme ||= Theme.new(seeds.keys, @stock.playable, @ready)
    def destiny = @destiny ||= @given.select { |row| row[:destiny] }.pluck(:card_id)

    def pick_main(around, first)
      picked = seeds.reject { |traits, _copies| traits.extra? }
      fill(picked, first, SIZE) { picked.values.sum }
      STAPLES.each { |kind, amount| fill(picked, staples(around).select { |traits| traits.kind == kind }, count(picked, kind) + amount) { count(picked, kind) } }
      best = candidates.reject { |traits| traits.missing?(around - [ traits ]) }.sort_by { |traits| [ -score(traits, around), traits.name ] }
      TARGETS.each { |kind, amount| fill(picked, best.select { |traits| traits.kind == kind && score(traits, around) >= WORTH }, amount) { count(picked, kind) } }
      fill(picked, best.select(&:monster?), FEWEST_MONSTERS) { count(picked, "Monster") }
      fill(picked, best.select { |traits| traits.monster? && score(traits, around) >= WORTH }, MOST_MONSTERS) { count(picked, "Monster") }
      fill(picked, best, SIZE) { picked.values.sum }
      picked
    end

    def partners
      @partners ||= begin
        main = @stock.playable.reject(&:extra?)
        named = main.select { |traits| seeds.keys.any? { |seed| seed.partner?(traits) } }
        (named + winning_set(main) + (seeds.keys.any?(&:needs_fusion_spell?) ? fusion_spells : [])).uniq.sort_by(&:name)
      end
    end

    def fusion_ready?(main)
      picks = ExtraPicks.new(main)
      @stock.playable.any? do |traits|
        traits.needs_fusion_spell? && seeds.keys.any? { |seed| traits.materials.include?(%("#{seed.name}")) } && picks.materials_in_deck?(traits)
      end
    end

    def winning_set(main)
      heads = main.select { |traits| seeds.keys.any? { |seed| traits.wins_with?(seed) || (seed == traits && main.any? { |other| seed.wins_with?(other) }) } }
      heads + main.select { |traits| heads.any? { |head| head.wins_with?(traits) } }
    end

    def fusion_spells = @stock.playable.select(&:fusion_spell?).max_by(1) { |traits| @ready.share(traits.name) }

    def candidates
      @candidates ||= theme.candidates.reject(&:extra?)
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
      return true if traits.fusion_spell? && others.none?(&:needs_fusion_spell?)
      return true if traits.quoted.any? && others.none? { |other| traits.mentions?(other) }
      return true if traits.kinds.any? && traits.kinds.none? { |kind| traits.kind?(kind) || others.any? { |other| other.kind?(kind) } }

      !traits.monster? && (traits.races + traits.attributes).any? && others.count { |other| traits.asks_for?(other) } < HELPED
    end

    def newer?(traits) = traits.era > seeds.keys.map(&:era).max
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
