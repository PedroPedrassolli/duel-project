class NewAccountWalk
  DAY = "domingo"
  TOP_LEVEL = 99
  FASTEST_WIN = 4
  DECK_SIZE = 40
  ANY_DECK = [ *1..24, *26..34, *101..104, *201..204, 223 ].freeze

  attr_reader :owned, :challenges

  def initialize
    @cards = Card.shown_to(nil).index_by(&:name)
    @packs = Pack.shown_to(nil).on_sale.includes(:pack_cards).to_a
    @lists = Economy::Challenges.shown_to(nil)
    @missions = Economy::Missions.shown_to(nil)
    @starters = Decks::EraStarter.shown_to(nil)
    @rivals = Characters::Roster.shown_to(nil).map(&:id)
    @by_id = @cards.values.index_by(&:id)
    @owned = Set[*starters, *prizes]
    walk
  end

  def closed = @packs - open_packs(codes: [])
  def closed_with_codes = @packs - open_packs(codes: Shop::Code.all.map { |code| Shop::Code.unlock_key(code["id"]) })
  def impossible_challenges = @lists.pluck(:number) - challenges

  def impossible_missions
    @missions.reject { |mission| rule_fits?(mission["regra"]) && prize_exists?(mission["premio"].to_h) }.pluck("id")
  end

  private

  def walk
    @challenges = possible_challenges
    loop do
      before = @owned.size
      open_packs(codes: []).each { |pack| @owned.merge(names_in(pack)) }
      break if @owned.size == before
    end
    @challenges = possible_challenges
  end

  def starters = @starters.flat_map { |starter| starter.main.keys + starter.extra.keys }

  def prizes
    listed = @missions.flat_map { |mission| mission["premio"].to_h.values_at("carta_da_vez", "carta_sorteada_entre") }
    @rivals.map { |id| Characters::Roster.find(id).signature } + (listed.flatten & @cards.keys)
  end

  def names_in(pack) = pack.pack_cards.map { |row| @by_id.fetch(row.card_id).name }

  def open_packs(codes:)
    eras = @cards.values.group_by(&:era).transform_values { |cards| progress(cards.map(&:name)) }
    shop = Shop::Availability.new(level: TOP_LEVEL, day: DAY, eras:, packs: @packs.to_h { |pack| [ pack.name, progress(names_in(pack)) ] },
                                  challenges: challenges.size, characters: @rivals,
                                  missions: @missions.pluck("id"), codes:)
    @packs.select { |pack| shop.of(pack)[:available] }
  end

  def progress(names) = { owned: names.count { |name| @owned.include?(name) }, cards: names.size }

  def possible_challenges
    by_card = ChallengeRecipes::ALL.select { |_number, recipe| ChallengeRecipes.cards(recipe).to_set <= @owned }.keys
    ANY_DECK | by_card | decks.flat_map { |main, extra| completed(main, extra) }
  end

  def decks
    monsters = @cards.values_at(*@owned).select { |card| card.card_type == "Monster" && !card.extra_deck? }
    kinds = monsters.uniq { |card| [ card.card_attribute, card.race, card.monster_types, card.attack.to_i <=> 1_500, card.level, card.era, card.name.include?("LV") ] }
    one_by_one = kinds.map { |card| [ [ card ], [] ] }
    levels = monsters.uniq(&:level)
    one_by_one + [ [ [], [] ], [ levels, [] ], [ monsters.first(Economy::Challenges::MAX_DECK), [] ] ] + era_decks(monsters)
  end

  def era_decks(monsters)
    mixed = monsters.group_by(&:era).values.flat_map { |cards| cards.first(DECK_SIZE / VrainsEra.era_groups(nil).size) }
    @era_decks = [ [ mixed, [] ], *@starters.map { |starter| [ copies(starter.main), copies(starter.extra) ] } ]
  end

  def copies(cards) = cards.flat_map { |name, quantity| [ @cards.fetch(name) ] * quantity }

  def completed(main, extra)
    rivals = main.size < DECK_SIZE ? @rivals.first(1) : @rivals
    rivals.flat_map { |rival| Economy::Challenges.completed(facts(main, extra, rival), @lists) }.uniq
  end

  def facts(main, extra, rival)
    Economy::Challenges::Facts.new(won: true, turns: FASTEST_WIN, counts: {}, summoned: [], used: [], main:, extra:, restricted: Set[], era_win: era_win(main + extra, rival))
  end

  def era_win(deck, rival) = Economy::EraWin.new(eras: deck.map(&:era).tally, rival:, turns: FASTEST_WIN)

  def rule_fits?(rule)
    rule.nil? || @era_decks.any? { |main, extra| @rivals.any? { |rival| era_win(main + extra, rival).fits?(rule) } }
  end

  def prize_exists?(prize)
    return true unless prize["raridade"]

    PackCard.joins(:card).exists?(rarity: Catalog::Importer::RARITIES.fetch(prize["raridade"]), card: { era: prize["era"] || Economy::Missions::NEW_ERAS })
  end
end
