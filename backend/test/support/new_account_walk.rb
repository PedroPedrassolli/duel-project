class NewAccountWalk
  DAY = "domingo"
  TOP_LEVEL = 99
  FASTEST_WIN = 4
  DECK_SIZE = 40
  LISTS = [ *Economy::Challenges::SHOWN, *Economy::EraChallenges::LIST ].freeze
  ANY_DECK = [ *1..24, *26..34, *101..104, *201..204 ].freeze
  RIVALS = Characters::Roster.all.map(&:id).freeze

  attr_reader :owned, :challenges

  def initialize
    @cards = Card.all.index_by(&:name)
    @packs = Pack.on_sale.includes(:pack_cards).to_a
    @by_id = @cards.values.index_by(&:id)
    @owned = Set[*starters, *prizes]
    walk
  end

  def closed = @packs - open_packs(codes: [])
  def closed_with_codes = @packs - open_packs(codes: Shop::Code.all.map { |code| Shop::Code.unlock_key(code["id"]) })
  def impossible_challenges = LISTS.pluck(:number) - challenges

  def impossible_missions
    Economy::Missions.all.reject { |mission| rule_fits?(mission["regra"]) && prize_exists?(mission["premio"].to_h) }.pluck("id")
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

  def starters = Decks::EraStarter.all.flat_map { |starter| starter.main.keys + starter.extra.keys }

  def prizes
    listed = Economy::Missions.all.flat_map { |mission| mission["premio"].to_h.values_at("carta_da_vez", "carta_sorteada_entre") }
    Characters::Roster.all.map(&:signature) + listed.flatten.compact
  end

  def names_in(pack) = pack.pack_cards.map { |row| @by_id.fetch(row.card_id).name }

  def open_packs(codes:)
    first_eras = @cards.values.select { |card| Card::ERA_GROUPS.fetch("gx").include?(card.era) }
    shop = Shop::Availability.new(level: TOP_LEVEL, day: DAY, total: progress(first_eras.map(&:name)), packs: @packs.to_h { |pack| [ pack.name, progress(names_in(pack)) ] },
                                  rules: Pack.pluck(:name, :availability).to_h, challenges: challenges.size, characters: RIVALS,
                                  missions: Economy::Missions.all.pluck("id"), codes:)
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
    mixed = monsters.group_by(&:era).values.flat_map { |cards| cards.first(DECK_SIZE / Card::ERA_GROUPS.size) }
    @era_decks = [ [ mixed, [] ], *Decks::EraStarter.all.map { |starter| [ copies(starter.main), copies(starter.extra) ] } ]
  end

  def copies(cards) = cards.flat_map { |name, quantity| [ @cards.fetch(name) ] * quantity }

  def completed(main, extra)
    rivals = main.size < DECK_SIZE ? RIVALS.first(1) : RIVALS
    rivals.flat_map { |rival| Economy::Challenges.completed(facts(main, extra, rival), LISTS) }.uniq
  end

  def facts(main, extra, rival)
    Economy::Challenges::Facts.new(won: true, turns: FASTEST_WIN, counts: {}, summoned: [], used: [], main:, extra:, restricted: Set[], era_win: era_win(main + extra, rival))
  end

  def era_win(deck, rival) = Economy::EraWin.new(eras: deck.map(&:era).tally, rival:, turns: FASTEST_WIN)

  def rule_fits?(rule)
    rule.nil? || @era_decks.any? { |main, extra| RIVALS.any? { |rival| era_win(main + extra, rival).fits?(rule) } }
  end

  def prize_exists?(prize)
    return true unless prize["raridade"]

    PackCard.joins(:card).exists?(rarity: Catalog::Importer::RARITIES.fetch(prize["raridade"]), card: { era: prize["era"] || Economy::Missions::NEW_ERAS })
  end
end
