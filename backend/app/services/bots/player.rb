module Bots
  class Player
    MISTAKES = { 1 => 0.2, 2 => 0.07, 3 => 0.0 }.freeze
    RESPONDS = { 1 => 0.6, 2 => 0.9, 3 => 1.0 }.freeze
    MAX_ACTIONS = 15
    MAX_ATTACKS = 5
    RISKY_ATTACK = 1500
    UNKNOWN_ATTACK = -2

    MONSTER = 0x1
    TRAP = 0x4
    QUICKPLAY = 0x10000
    LINK = 0x4000000
    EQUIP = 0x40000
    COUNTER = 0x100000
    ATTACK = 0x1
    DEFENSE = 0x4

    TO_HAND = 506
    ATTACK_TARGET = 549
    MOMENTS = %w[attack summon chain chain_solved].freeze
    NEGATE_ATTACK = "Duel.NegateAttack(".freeze
    GOOD_FOR_OWNER = [ TO_HAND, 508, 509, 518, 527 ].freeze

    RULES = %i[select_idlecmd select_battlecmd select_card select_unselect_card select_tribute select_chain
               select_effectyn select_yesno select_position sort_card sort_chain announce_race announce_attrib].freeze

    HUNTER_WITH_7_WEAPONS = 1_525_329
    REGULATION_OF_TRIBE = 296_499
    TRIBE_INFECTING_VIRUS = 33_184_167
    ARRAY_OF_REVEALING_LIGHT = 69_296_555
    GEOMANCER_OF_THE_ICE_BARRIER = 56_704_140
    SWORD_BREAKER = 64_689_404
    SHIENS_ADVISOR = 98_126_725
    AIMED_AT_THEM = [ HUNTER_WITH_7_WEAPONS, REGULATION_OF_TRIBE, TRIBE_INFECTING_VIRUS, ARRAY_OF_REVEALING_LIGHT,
                      GEOMANCER_OF_THE_ICE_BARRIER, SWORD_BREAKER, SHIENS_ADVISOR ].freeze

    EXODIA_PIECES = [ 33_396_948, 8_124_921, 44_519_536, 70_903_634, 7_902_349 ].freeze
    PIECE_VALUE = 9000

    DARK_HOLE = 53_129_443
    HEAVY_STORM = 19_613_556
    GIANT_TRUNADE = 42_703_248
    MYSTICAL_SPACE_TYPHOON = 5_318_639
    TWISTER = 45_939_841
    DUST_TORNADO = 60_082_869
    SNIPE_HUNTER = 84_290_642
    RAIGEKI_BREAK = 4_178_474
    ABYSS_SOLDIER = 18_318_842
    BRIONAC = 511_002_993
    CHICK_THE_YELLOW = 61_587_183
    EXILED_FORCE = 74_131_780
    NOBLEMAN_OF_CROSSOUT = 71_044_499
    SHIELD_CRUSH = 30_683_373
    STAMPING_DESTRUCTION = 81_385_346
    BREAKER = 71_413_901
    MOBIUS = 4_929_256
    CLIFF_THE_TRAP_REMOVER = 6_967_870
    WABOKU = 12_607_053
    ALTAR_FOR_TRIBUTE = 21_070_956
    INTERDIMENSIONAL_MATTER_TRANSPORTER = 36_261_276
    DEAL_OF_PHANTOM = 69_122_763
    CANNON_SOLDIER = 11_384_280
    TOON_CANNON_SOLDIER = 79_875_176
    AMAZONESS_ARCHER = 91_869_203
    GEAR_GOLEM = 30_190_809
    TRADING_PLACES = 63_875_853
    OOPS = 55_573_346
    EXTRA_FOOLISH_BURIAL = 57_995_165
    PINPOINT_DASH = 94_431_029
    OJAMA_DUO = 14_470_845
    OBSESSIVE_UVUALOOP = 98_806_751
    DD_SEEKER = 89_015_998
    PERFORMAPAL_POPPERUP = 11_481_610
    CONTACT_C = 87_170_768
    CAREFUL = {
      DARK_HOLE => :behind_in_monsters,
      HEAVY_STORM => :behind_in_spells,
      GIANT_TRUNADE => :behind_in_spells,
      MYSTICAL_SPACE_TYPHOON => :their_spells,
      TWISTER => :their_spells,
      DUST_TORNADO => :their_spells,
      STAMPING_DESTRUCTION => :their_spells,
      BREAKER => :their_spells,
      MOBIUS => :their_spells,
      CLIFF_THE_TRAP_REMOVER => :their_spells,
      EXILED_FORCE => :their_monsters,
      NOBLEMAN_OF_CROSSOUT => :their_monsters,
      SHIELD_CRUSH => :their_monsters,
      SNIPE_HUNTER => :their_cards,
      RAIGEKI_BREAK => :their_cards,
      ABYSS_SOLDIER => :their_cards,
      BRIONAC => :their_cards,
      CHICK_THE_YELLOW => :their_cards,
      WABOKU => :under_attack,
      ALTAR_FOR_TRIBUTE => :under_attack,
      INTERDIMENSIONAL_MATTER_TRANSPORTER => :under_attack,
      DEAL_OF_PHANTOM => :under_attack,
      CANNON_SOLDIER => :almost_won,
      TOON_CANNON_SOLDIER => :almost_won,
      AMAZONESS_ARCHER => :almost_won,
      GEAR_GOLEM => :almost_won,
      TRADING_PLACES => :never,
      OOPS => :never,
      EXTRA_FOOLISH_BURIAL => :never,
      PINPOINT_DASH => :never,
      OJAMA_DUO => :never,
      OBSESSIVE_UVUALOOP => :never,
      DD_SEEKER => :never,
      PERFORMAPAL_POPPERUP => :never,
      CONTACT_C => :never
    }.freeze
    ALMOST_WON = 1000

    def initialize(team:, skill:, random:, codes:)
      @team = team
      @skill = skill
      @random = random
      @codes = codes
      @guesser = RandomPlayer.new(random, codes)
      @activated = Hash.new(0)
      @attacks = Hash.new(0)
    end

    def choose(view)
      new_turn(view[:turn])
      @view = view
      prompt = view[:prompt]
      type = prompt[:type].to_sym
      return guess(prompt) if RULES.exclude?(type) || mistaken?

      send(type, prompt)
    end

    def may_stop_own_attack?(view)
      @view = view
      my_attack? && asked_about(view[:prompt]).any? { |code| stops_attacks?(code) }
    end

    def guess(prompt) = @guesser.choose(prompt)

    def ambush?(code) = type?(code, TRAP | QUICKPLAY)

    private

    def mistaken? = @random.rand < MISTAKES.fetch(@skill) && !may_stop_own_attack?(@view)

    def new_turn(turn)
      return if turn == @turn

      @turn = turn
      @actions = 0
      @activated.clear
      @attacks.clear
      @cornered = false
    end

    def select_idlecmd(prompt)
      @actions += 1
      action = (special_summon(prompt) || activate(prompt) || normal_summon(prompt) || set_monster(prompt) ||
                set_spell_or_trap(prompt) || reposition(prompt) if @actions <= MAX_ACTIONS)
      action || end_main(prompt)
    end

    def special_summon(prompt)
      cards = prompt[:spsummonable]
      strongest = monsters(mine).map { |card| card[:atk].to_i }.max.to_i
      index = cards.each_index.reject { |i| weak_link?(cards[i][:code], strongest) }.max_by { |i| attack_of(cards[i][:code]) }
      { command: "spsummon", index: } if index
    end

    def weak_link?(code, strongest) = type?(code, LINK) && attack_of(code) < strongest

    def activate(prompt)
      cards = prompt[:activatable]
      index = cards.index { |card| !type?(card[:code], TRAP) && usable?(card) }
      return unless index

      count_use(cards[index])
      { command: "activate", index: }
    end

    def usable?(card) = worth_it?(card[:code]) && @activated[card.values_at(:code, :description)] < 2

    def count_use(card) = @activated[card.values_at(:code, :description)] += 1

    def worth_it?(code)
      return monsters(mine).any? { |card| !card[:face_down] } if type?(code, EQUIP)
      return false if my_attack? && stops_attacks?(code)

      case CAREFUL[code]
      when :behind_in_monsters then monsters(theirs).size > monsters(mine).size
      when :behind_in_spells then spells(theirs).size > spells(mine).size
      when :their_spells then spells(theirs).any?
      when :their_monsters then monsters(theirs).any?
      when :their_cards then monsters(theirs).any? || spells(theirs).any?
      when :under_attack then under_attack?
      when :almost_won then theirs[:lp] <= ALMOST_WON
      when :never then false
      else true
      end
    end

    def normal_summon(prompt)
      cards = prompt[:summonable]
      strongest = monsters(mine).map { |card| card[:atk].to_i }.max.to_i
      options = cards.each_index.reject { |i| weak_tribute?(cards[i][:code], strongest) || exodia?(cards[i][:code]) }
      index = options.max_by { |i| attack_of(cards[i][:code]) }
      return unless index
      return if attack_of(cards[index][:code]) < threat && prompt[:msetable].any? { |card| can_set?(card[:code]) }

      { command: "summon", index: }
    end

    def weak_tribute?(code, strongest) = level_of(code) >= 5 && attack_of(code) <= strongest

    def can_set?(code) = level_of(code) <= 4 && !exodia?(code)

    def exodia?(code) = EXODIA_PIECES.include?(code)

    def set_monster(prompt)
      options = prompt[:msetable].each_index.select { |i| can_set?(prompt[:msetable][i][:code]) }
      index = options.max_by { |i| defense_of(prompt[:msetable][i][:code]) }
      { command: "mset", index: } if index
    end

    def set_spell_or_trap(prompt)
      index = prompt[:ssetable].index { |card| ambush?(card[:code]) }
      { command: "sset", index: } if index
    end

    def reposition(prompt)
      index = prompt[:repositionable].each_index.find do |i|
        card = mine[:monsters][prompt[:repositionable][i][:sequence]]
        card && switch_position?(card)
      end
      { command: "reposition", index: } if index
    end

    def switch_position?(card)
      return card[:defense] && card[:atk].to_i > threat if @view[:phase] == "main1"

      !card[:defense] && card[:atk].to_i < threat && card[:def].to_i > card[:atk].to_i
    end

    def end_main(prompt)
      return { command: "battle" } if prompt[:to_bp] && @view[:phase] == "main1" && monsters(mine).any? { |card| !card[:defense] }
      return { command: "end" } if prompt[:to_ep]

      guess(prompt)
    end

    def select_battlecmd(prompt)
      index, target = best_attack(prompt[:attackable])
      @cornered = index.nil? && !prompt[:to_m2] && !prompt[:to_ep]
      if index
        @target = target
        @attacks[prompt[:attackable][index][:sequence]] += 1
        return { command: "attack", index: }
      end
      return { command: "main2" } if prompt[:to_m2]
      return { command: "end" } if prompt[:to_ep]

      { command: "attack", index: 0 }
    end

    def best_attack(attackable)
      powers = ready_attackers(attackable)
      targets = theirs[:monsters].each_index.select { |sequence| theirs[:monsters][sequence] }
      return [ powers.max_by(&:last)&.first ] if targets.empty?

      attacks = targets.product(powers.to_a).filter_map do |sequence, (index, power)|
        value = target_value(theirs[:monsters][sequence], power)
        [ index, sequence, value, power ] if value
      end
      attacks.max_by { |_index, _sequence, value, power| [ value, -power ] }
    end

    def ready_attackers(attackable)
      ready = attackable.each_index.reject { |index| @attacks[attackable[index][:sequence]] >= MAX_ATTACKS }
      ready.to_h { |index| [ index, mine[:monsters][attackable[index][:sequence]]&.dig(:atk).to_i ] }
    end

    def target_value(card, power)
      return (0 if power >= RISKY_ATTACK) if card[:face_down]

      attack = card[:atk].to_i
      return attack + 1 if power > (card[:defense] ? card[:def].to_i : attack)

      1 if even_trade?(card, power)
    end

    def even_trade?(card, power)
      !card[:defense] && power == card[:atk].to_i && power.positive? && monsters(mine).size > monsters(theirs).size
    end

    def select_card(prompt)
      cards = prompt[:cards]
      if prompt[:hint] == ATTACK_TARGET
        planned = cards.index { |card| card[:controller] != @team && card[:sequence] == @target }
        return { indexes: [ planned || cards.each_index.min_by { |i| value_of(cards[i]) } ] }
      end
      ranked = cards.each_index.sort_by { |i| -score(cards[i], prompt[:hint]) }
      { indexes: ranked.first(prompt[:min].clamp(1, cards.size)) }
    end

    def select_unselect_card(prompt)
      return { index: -1 } if prompt[:selectable].empty? || (prompt[:finishable] && !@cornered)

      { index: prompt[:selectable].each_index.max_by { |i| score(prompt[:selectable][i], prompt[:hint]) } }
    end

    def score(card, hint)
      return (hint == TO_HAND ? PIECE_VALUE : -PIECE_VALUE) if exodia?(card[:code]) && card[:controller] == @team

      value = value_of(card)
      good_for_owner = GOOD_FOR_OWNER.include?(hint)
      (card[:controller] == @team) == good_for_owner ? value : -value
    end

    def value_of(card)
      on_field = side(card[:controller])[:monsters][card[:sequence]] if card[:location] == Duel::Query::MONSTERS
      return on_field[:atk].to_i if on_field&.key?(:atk)
      return 1200 if card[:code].to_i.zero?

      type?(card[:code], MONSTER) ? attack_of(card[:code]) : 1000
    end

    def select_tribute(prompt)
      indexes = RandomPlayer.tributes(prompt, prompt[:cards].each_index.sort_by { |i| value_of(prompt[:cards][i]) })
      indexes ? { indexes: } : guess(prompt)
    end

    def select_chain(prompt)
      chains = prompt[:chains]
      return { index: 0 } if prompt[:forced]
      return { index: own_effect(chains) } if prompt[:spe_count].to_i.positive?

      types = response_types
      index = chains.index { |card| type?(card[:code], types) && worth_it?(card[:code]) } if types && @random.rand < RESPONDS.fetch(@skill)
      { index: index || -1 }
    end

    def own_effect(chains)
      index = chains.index { |card| usable?(card) && !(my_move? && ambush?(card[:code])) }
      return -1 unless index

      count_use(chains[index])
      index
    end

    def asked_about(prompt) = [ prompt[:code], *prompt[:chains]&.pluck(:code) ].compact

    def moments = @view[:events].to_a.reverse.select { |item| MOMENTS.include?(item[:type]) }
    def last_event = moments.first

    def mover
      event = last_event
      event && (event[:type] == "attack" ? event.dig(:attacker, :controller) : event[:controller])
    end

    def my_move? = mover == @team
    def their_move? = mover == 1 - @team
    def under_attack? = their_move? && last_event[:type] == "attack" && @view[:phase] == "battle"

    def my_attack?
      cause = moments.find { |item| item[:type] != "chain" }
      @view[:phase] == "battle" && cause&.dig(:attacker, :controller) == @team
    end

    def response_types
      return unless their_move?
      return COUNTER if last_event[:type] == "chain"

      TRAP | QUICKPLAY if @view[:turn_team] != @team
    end

    def select_effectyn(prompt) = { yes: worth_it?(prompt[:code]) }
    def select_yesno(_prompt) = { yes: true }

    def select_position(prompt)
      attack = attack_of(prompt[:code]) >= threat || attack_of(prompt[:code]) >= defense_of(prompt[:code])
      preferred = attack ? [ ATTACK, DEFENSE ] : [ DEFENSE, ATTACK ]
      position = preferred.find { |bit| prompt[:positions].anybits?(bit) }
      position ? { position: } : guess(prompt)
    end

    def announce_race(prompt) = declare(prompt, :race)
    def announce_attrib(prompt) = declare(prompt, :attribute)

    def declare(prompt, trait)
      codes = aimed_at_them? ? monsters(theirs).filter_map { |card| card[:code] } : @codes
      options = codes.filter_map { |code| card(code)&.public_send(trait) }.select { |bits| bits.anybits?(prompt[:available]) }
      best = options.tally.max_by(prompt[:count], &:last).map(&:first)
      best.size == prompt[:count] ? { mask: best.sum } : guess(prompt)
    end

    def aimed_at_them?
      last_event&.dig(:type) == "chain" && (their_move? || AIMED_AT_THEM.include?(last_event[:code]))
    end

    def sort_card(_prompt) = {}
    alias sort_chain sort_card

    def mine = side(@team)
    def theirs = side(1 - @team)
    def side(team) = @view[:sides][team]
    def monsters(side) = side[:monsters].compact
    def spells(side) = [ *side[:spells], side[:field_spell] ].compact

    def threat = monsters(theirs).reject { |card| card[:face_down] }.map { |card| card[:atk].to_i }.max.to_i

    def card(code) = Duel::Engine.cards.find(code)

    def attack_of(code)
      found = card(code)
      return 0 unless found

      found.attack == UNKNOWN_ATTACK && found.level >= 7 ? found.level * 400 : [ found.attack, 0 ].max
    end

    def defense_of(code) = [ card(code)&.defense || 0, 0 ].max
    def level_of(code) = card(code)&.level || 0
    def type?(code, flags) = (card(code)&.type || 0).anybits?(flags)
    def stops_attacks?(code) = Duel::Engine.scripts.read("c#{code}.lua").to_s.include?(NEGATE_ATTACK)
  end
end
