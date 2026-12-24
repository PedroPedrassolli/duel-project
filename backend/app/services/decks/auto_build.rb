module Decks
  class AutoBuild
    class Refused < StandardError; end

    SIZE = 40
    MONSTERS = 22
    OTHERS = 18
    MOST_MONSTERS = 27
    LIMITS = { ritual_monster?: 6, tuner?: 8, field?: 3, equip?: 3, fusion_spell?: 4, trap?: 11 }.freeze
    QUALITY = 1.5
    USELESS = 10
    WHOLE_FAMILY = { "Monster" => 2, "Spell" => 0.35, "Trap" => 0.35 }.freeze
    FAMILY_BONUS = 1
    CORE_ONLY = { "Monster" => 0.3, "Spell" => 0.2, "Trap" => 0.2 }.freeze
    WORTH = 4
    ROUNDS = 3
    TRIBUTES = 4
    MOST_TRIBUTES = 9
    SUMMONERS = 5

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

    def picked = @picked ||= best_main.then { |main| main.merge(pick_extra(main)) }

    def best_main
      core = main_deck(whole_family: false)
      return core unless theme.family_deck?

      family = main_deck(whole_family: true)
      average_strength(family) + FAMILY_BONUS >= average_strength(core) ? family : core
    end

    def main_deck(whole_family:)
      @whole_family = whole_family
      main = theme.core.to_h { |traits| [ traits, @stock.copies(traits) ] }
      ROUNDS.times { main = pick_main(main) }
      main
    end

    def average_strength(main) = main.sum { |traits, copies| strength(traits) * copies } / main.values.sum

    def theme = @theme ||= Theme.new(seeds.keys, @stock, @ready)
    def partners = @partners ||= Partners.new(seeds.keys, allowed, @ready, theme)
    def destiny = @destiny ||= @given.select { |row| row[:destiny] }.pluck(:card_id)

    def pick_main(around)
      fusion_spells = partners.fusion_spells(fusions(around))
      picked = seeds.reject { |traits, _copies| traits.extra? }
      fill(picked, partners.to_a + fusion_spells, SIZE) { picked.values.sum }

      scores = scores_in(around, fusion_spells)
      best = scores.keys.sort_by { |traits| [ -scores[traits], traits.name ] }
      good = best.select { |traits| scores[traits] >= WORTH }
      monsters, others = good.partition(&:monster?)
      fill(picked, monsters, MONSTERS) { amount(picked, &:monster?) }
      fill(picked, others, OTHERS) { picked.values.sum - amount(picked, &:monster?) }
      fill(picked, monsters, MOST_MONSTERS) { amount(picked, &:monster?) }
      fill(picked, best, SIZE) { picked.values.sum }
      picked
    end

    def fusions(main)
      picks = ExtraPicks.new(main)
      @stock.playable.select { |traits| traits.needs_fusion_spell? && (seeds.key?(traits) || (whole?(traits) && picks.materials_in_deck?(traits))) }
    end

    def scores_in(around, fusion_spells)
      needs = Needs.new(around)
      candidates.reject { |traits| traits.missing?(around.keys - [ traits ]) || (traits.fusion_spell? && fusion_spells.exclude?(traits)) }
                .index_with { |traits| score(traits, met: needs.met?(traits)) }
    end

    def score(traits, met:)
      share = whole?(traits) ? WHOLE_FAMILY : CORE_ONLY
      points = theme.points(traits) * share.fetch(traits.kind)
      return points + strength(traits) if met

      points + (QUALITY * traits.alone) - (traits.monster? ? 0 : USELESS)
    end

    def strength(traits) = Staples.points.fetch(traits.name) { QUALITY * traits.quality }

    def whole?(traits) = @whole_family && theme.family?(traits)
    def allowed = @allowed ||= @stock.playable.reject { |traits| seeds.keys.any? { |seed| traits.forbids?(seed) } }
    def candidates = @candidates ||= ((theme.candidates & allowed) + staples).uniq.reject(&:extra?)
    def staples = allowed.select { |traits| Staples.points.key?(traits.name) && traits.era <= theme.era }

    def amount(picked, &) = picked.sum { |traits, copies| yield(traits) ? copies : 0 }

    def fill(picked, cards, most)
      cards.each do |traits|
        room = [ most - yield, SIZE - picked.values.sum ].min
        break if room <= 0

        copies = [ room, @stock.copies(traits) - picked.fetch(traits, 0), *rooms(picked, traits) ].min
        picked[traits] = picked.fetch(traits, 0) + copies if copies.positive?
      end
    end

    def rooms(picked, traits)
      rooms = LIMITS.filter_map { |trait, most| most - amount(picked, &trait) if traits.public_send(trait) }
      traits.tribute? ? [ *rooms, tributes_for(picked, traits) - amount(picked, &:tribute?) ] : rooms
    end

    def tributes_for(picked, traits) = amount(picked) { |other| other != traits && other.summons?(traits) } >= SUMMONERS ? MOST_TRIBUTES : TRIBUTES

    def pick_extra(main)
      picks = ExtraPicks.new(main)
      picked = seeds.select { |traits, _copies| traits.extra? }
      possible = theme.candidates.select { |traits| traits.extra? && picks.possible?(traits) }
      best = possible.sort_by { |traits| [ -theme.points(traits) - strength(traits), traits.name ] }
      best.first([ Validator::SIZES["extra"].max - picked.values.sum, 0 ].max).each { |traits| picked[traits] = 1 }
      picked
    end
  end
end
