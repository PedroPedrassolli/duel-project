module Economy
  module Challenges
    Facts = Struct.new(:won, :draw, :turns, :opponent_turn, :win_reason, :counts, :summoned, :used, :finisher, :main, :extra,
                       :restricted, :era_win, keyword_init: true) do
      def count(name) = counts.fetch(name, 0)
      def monsters = main.select { |card| card.card_type == "Monster" }
      def deck = main + extra
    end

    SACRED_BEASTS = [ "Uria, Lord of Searing Flames", "Hamon, Lord of Striking Thunder", "Raviel, Lord of Phantasms" ].freeze
    DARK_SCORPIONS = [ "Don Zaloog", "Dark Scorpion - Chick the Yellow", "Dark Scorpion - Cliff the Trap Remover",
                       "Dark Scorpion - Gorg the Strong", "Dark Scorpion - Meanae the Thorn" ].freeze

    def self.delimited(number) = number.to_fs(:delimited, delimiter: ".")
    def self.level_at_most(level) = [ "sem monstros de nível #{level} ou menos", ->(card) { card.level.to_i <= level } ]
    def self.level_at_least(level) = [ "sem monstros de nível #{level} ou mais", ->(card) { card.level.to_i >= level } ]
    def self.attack_at_most(attack) = [ "sem monstros com #{delimited(attack)} de ATK ou menos", ->(card) { card.attack.to_i <= attack } ]
    def self.attack_at_least(attack) = [ "sem monstros com #{delimited(attack)} de ATK ou mais", ->(card) { card.attack.to_i >= attack } ]

    COUNTS = [
      [ "battle_damage", 10_000, "Causar %s ou mais de dano de batalha num duelo" ],
      [ "reflected_damage", 2_000, "Devolver %s ou mais de dano de batalha ao oponente que atacou" ],
      [ "direct_damage", 10_000, "Causar %s ou mais de dano com ataques diretos num duelo" ],
      [ "damage", 15_000, "Causar %s ou mais de dano num duelo" ],
      [ "battle_destroyed", 10, "Destruir %s monstros do oponente em batalha num duelo" ],
      [ "effect_destroyed_monsters", 10, "Destruir %s monstros do oponente com efeitos num duelo" ],
      [ "banished_monsters", 5, "Remover do jogo %s monstros do oponente com efeitos num duelo" ],
      [ "normal_summons", 7, "Fazer %s Invocações-Normal num duelo" ],
      [ "flip_summons", 5, "Fazer %s Invocações-Virada num duelo" ],
      [ "fusion_summons", 3, "Fazer %s Invocações-Fusão num duelo" ],
      [ "ritual_summons", 2, "Fazer %s Invocações-Ritual num duelo" ],
      [ "special_summons", 10, "Fazer %s Invocações-Especiais num duelo" ],
      [ "tokens", 8, "Invocar %s fichas num duelo" ],
      [ "union_equips", 3, "Equipar %s monstros União num duelo" ],
      [ "toon_direct_damage", 8_000, "Causar %s de dano com ataques diretos de monstros Toon" ],
      [ "spells", 12, "Ativar magias %s vezes num duelo" ],
      [ "quick_spells_on_opponent_turn", 3, "Ativar magias rápidas %s vezes no turno do oponente" ],
      [ "traps", 6, "Ativar %s armadilhas num duelo" ],
      [ "negations", 3, "Negar %s vezes cartas, efeitos ou ataques do oponente num duelo" ],
      [ "controls_taken", 3, "Tomar o controle de monstros do oponente %s vezes num duelo" ],
      [ "max_chain", 4, "Formar uma corrente de %s elos" ],
      [ "spell_counters_used", 6, "Usar %s marcadores de magia num duelo" ],
      [ "hand_discards", 6, "Fazer o oponente descartar %s cartas da mão num duelo" ],
      [ "recovered", 8_000, "Recuperar %s PV ou mais num duelo" ]
    ].freeze
    BIG_DAMAGE = 8_000
    FAST_WINS = [ 7, 5, 4 ].freeze
    COIN_STREAK = 5
    YATA_TURNS = 3
    RESULTS = [
      [ "Vencer uma partida melhor de três", nil ],
      [ "Empatar um duelo", ->(duel) { duel.draw } ]
    ].freeze
    WINS = [
      [ "Vencer sem sofrer dano", ->(duel) { duel.count("damage_taken").zero? } ],
      [ "Causar #{delimited(BIG_DAMAGE)} ou mais de dano num turno e vencer", ->(duel) { duel.count("max_turn_damage") >= BIG_DAMAGE } ],
      [ "Causar #{delimited(BIG_DAMAGE)} ou mais de dano com um só ataque ou efeito e vencer", ->(duel) { duel.count("max_hit") >= BIG_DAMAGE } ],
      [ "Vencer porque o oponente ficou sem cartas para comprar", ->(duel) { duel.win_reason == BonusCalculator::DECK_OUT } ],
      *FAST_WINS.map { |turns| [ "Vencer em até #{turns} turnos", ->(duel) { duel.turns <= turns } ] },
      [ "Vencer no turno do oponente", ->(duel) { duel.opponent_turn } ],
      [ "Vencer com Exodia", ->(duel) { duel.win_reason == 0x10 } ],
      [ "Vencer com a Contagem Final", ->(duel) { duel.win_reason == 0x11 } ],
      [ "Vencer com a Tábua do Destino", ->(duel) { duel.win_reason == 0x15 } ],
      [ "Vencer a partida inteira com o efeito de uma carta", nil ],
      [ "Deixar o oponente #{YATA_TURNS} turnos sem comprar com Yata-Garasu e vencer", ->(duel) { duel.count("yata_turns") >= YATA_TURNS } ],
      [ "Invocar XYZ - Dragão Canhão e vencer", ->(duel) { duel.summoned.include?("XYZ-Dragon Cannon") } ],
      [ "Invocar VWXYZ-Dragão Catapulta Canhão e vencer", ->(duel) { duel.summoned.include?("VWXYZ-Dragon Catapult Cannon") } ],
      [ "Invocar Uria, o Senhor das Chamas Cortantes, e vencer", ->(duel) { duel.summoned.include?(SACRED_BEASTS[0]) } ],
      [ "Invocar Hamon, o Senhor do Trovão Impactante, e vencer", ->(duel) { duel.summoned.include?(SACRED_BEASTS[1]) } ],
      [ "Invocar Raviel, o Senhor dos Fantasmas, e vencer", ->(duel) { duel.summoned.include?(SACRED_BEASTS[2]) } ],
      [ "Invocar duas Bestas Sagradas diferentes no mesmo duelo e vencer", ->(duel) { (SACRED_BEASTS & duel.summoned).size >= 2 } ],
      [ "Usar Furacão Delta Ojama!! e vencer", ->(duel) { duel.used.include?("Ojama Delta Hurricane!!") } ],
      [ "Usar Enorme Revolução e vencer", ->(duel) { duel.used.include?("Huge Revolution") } ],
      [ "Invocar Grande Moth Final Perfeito e vencer", ->(duel) { duel.summoned.include?("Perfectly Ultimate Great Moth") } ],
      [ "Invocar Guardião do Portão e vencer", ->(duel) { duel.summoned.include?("Gate Guardian") } ],
      [ "Invocar Valkyrion, o Guerreiro Imã, e vencer", ->(duel) { duel.summoned.include?("Valkyrion the Magna Warrior") } ],
      [ "Invocar Sábio Negro e vencer", ->(duel) { duel.summoned.include?("Dark Sage") } ],
      [ "Invocar Dom Zaloog e os quatro Escorpiões das Trevas no mesmo duelo e vencer", ->(duel) { (DARK_SCORPIONS - duel.summoned).empty? } ],
      [ "Usar Junção dos Escorpião das Trevas e vencer", ->(duel) { duel.used.include?("Mustering of the Dark Scorpions") } ],
      [ "Vencer com o golpe final de Servo Caveira", ->(duel) { duel.finisher == BonusCalculator::SKULL_SERVANT } ]
    ].freeze
    WITHOUT = [
      [ "sem monstros de Efeito", ->(card) { card.monster_types.include?("Effect") } ],
      level_at_most(4),
      level_at_least(5),
      level_at_least(2),
      nil,
      attack_at_most(1_500),
      attack_at_least(1_500),
      attack_at_least(1)
    ].freeze
    ATTRIBUTES = { "LIGHT" => "LUZ", "DARK" => "TREVAS", "WATER" => "ÁGUA", "FIRE" => "FOGO", "EARTH" => "TERRA", "WIND" => "VENTO" }.freeze
    RACES = { "Dragon" => "Dragão", "Zombie" => "Zumbi", "Fiend" => "Demônio", "Pyro" => "Piro", "Sea Serpent" => "Serpente Marinha",
              "Rock" => "Rocha", "Machine" => "Máquina", "Fish" => "Peixe", "Dinosaur" => "Dinossauro", "Insect" => "Inseto",
              "Beast" => "Besta", "Beast-Warrior" => "Besta-Guerreira", "Plant" => "Planta", "Aqua" => "Aqua", "Warrior" => "Guerreiro",
              "Winged Beast" => "Besta Alada", "Fairy" => "Fada", "Spellcaster" => "Mago", "Thunder" => "Trovão", "Reptile" => "Réptil" }.freeze
    ONLY = [
      *ATTRIBUTES.map { |attribute, name| [ "só com monstros de #{name}", ->(card) { card.card_attribute == attribute } ] },
      *RACES.map { |race, name| [ "só com monstros do tipo #{name}", ->(card) { card.race == race } ] },
      [ "só com monstros com \"LV\" no nome", ->(card) { card.name.include?("LV") } ],
      [ "só com monstros \"Elemental HERO\"", ->(card) { card.name.downcase.start_with?("elemental hero") } ],
      [ "só com monstros Espírito", ->(card) { card.monster_types.include?("Spirit") } ],
      [ "só com monstros Toon", ->(card) { card.monster_types.include?("Toon") } ]
    ].freeze
    LEVELS = (1..12).to_a.freeze
    MAX_DECK = 60
    DECKS = [
      [ "Vencer com um deck sem monstros no Deck Principal", ->(duel) { duel.monsters.empty? } ],
      [ "Vencer com um deck sem monstros, nem no Extra", ->(duel) { duel.monsters.empty? && duel.extra.empty? } ],
      [ "Vencer com um deck sem armadilhas", ->(duel) { duel.main.none? { |card| card.card_type == "Trap" } } ],
      [ "Vencer com um deck sem magias", ->(duel) { duel.main.none? { |card| card.card_type == "Spell" } } ],
      [ "Vencer com um deck sem magias nem armadilhas", ->(duel) { duel.main.size == duel.monsters.size } ],
      [ "Vencer com um deck de #{MAX_DECK} cartas", ->(duel) { duel.main.size == MAX_DECK } ],
      [ "Vencer com um deck sem cartas proibidas, limitadas ou semilimitadas", ->(duel) { duel.deck.none? { |card| duel.restricted.include?(card.id) } } ],
      [ "Vencer com um deck com só uma cópia de cada carta", ->(duel) { duel.deck.uniq.size == duel.deck.size } ],
      [ "Vencer sem oferecer nenhum monstro como tributo", ->(duel) { duel.count("tributes").zero? } ],
      [ "Vencer sem Invocação-Especial", ->(duel) { duel.count("special_summons").zero? } ],
      [ "Vencer sem Invocação-Normal", ->(duel) { duel.count("normal_summons").zero? } ]
    ].freeze
    ALL_LEVELS = [ "Vencer com um deck com monstros de todos os níveis (#{LEVELS.first} a #{LEVELS.last})",
                   ->(duel) { (LEVELS - duel.monsters.map(&:level)).empty? } ].freeze
    LUCK = [ "Acertar a moeda #{COIN_STREAK} vezes seguidas", ->(duel) { duel.count("coin_streak") >= COIN_STREAK } ].freeze

    LIST = [
      *COUNTS.map { |name, minimum, label| [ format(label, delimited(minimum)), :always, ->(duel) { duel.count(name) >= minimum } ] },
      *RESULTS.map { |label, check| [ label, :always, check ] },
      *WINS.map { |label, check| [ label, :win, check ] },
      *WITHOUT.map { |label, banned| label ? [ "Vencer com um deck #{label}", :win, ->(duel) { duel.monsters.none?(&banned) } ] : [ ALL_LEVELS[0], :win, ALL_LEVELS[1] ] },
      *ONLY.map { |label, wanted| [ "Vencer com um deck #{label}", :win, ->(duel) { duel.monsters.any? && duel.monsters.all?(&wanted) } ] },
      *DECKS.map { |label, check| [ label, :win, check ] },
      [ LUCK[0], :always, LUCK[1] ]
    ].each_with_index.map { |(label, scope, check), index| { number: index + 1, label:, scope:, check: } }.freeze
    SHOWN = LIST.select { |challenge| challenge[:check] }.freeze

    module_function

    def all = SHOWN + EraChallenges::LIST

    def shown_to(user, list = all)
      eras = VrainsEra.eras(user)
      list.filter_map { |challenge| version(challenge, eras) if eras.include?(challenge.fetch(:era, Card::ERAS.first)) }
    end

    def version(challenge, eras) = eras.include?(VrainsEra::ID) ? challenge : challenge.merge(challenge.fetch(:before_vrains, {}))

    def completed(duel, list = LIST)
      list.filter_map do |challenge|
        next if challenge[:check].nil? || (challenge[:scope] == :win && !duel.won)

        challenge[:number] if challenge[:check].call(duel)
      end
    end

    def label(number, user = nil) = version(all.find { |challenge| challenge[:number] == number }, VrainsEra.eras(user))[:label]
  end
end
