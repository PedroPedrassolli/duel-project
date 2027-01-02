module Shop
  class Availability
    DAYS = %w[domingo segunda terca quarta quinta sexta sabado].freeze
    ON_DAY = { "domingo" => "num domingo", "segunda" => "numa segunda", "terca" => "numa terça", "quarta" => "numa quarta",
               "quinta" => "numa quinta", "sexta" => "numa sexta", "sabado" => "num sábado" }.freeze

    OPEN = { available: true, hint: nil, progress: nil }.freeze

    def self.for(user, day: DAYS[Time.current.wday])
      progress = Collections::Progress.new(user)
      names = Pack.pluck(:id, :name).to_h
      new(level: user.level, day:, eras: progress.eras.index_by { |era| era[:id] },
          packs: progress.packs.to_h { |pack| [ names.fetch(pack[:id]), pack ] },
          characters: user.character_wins.pluck(:character), challenges: UserChallenge.where(user:).count,
          missions: user.mission_completions.where(period: Economy::Missions::ONCE).pluck(:mission), codes: user.code_unlocks.pluck(:code),
          kept: names.values_at(*user.kept_pack_ids))
    end

    def self.open_packs(user)
      shop = self.for(user)
      Pack.shown_to(user).on_sale.order(:position, :id).select { |pack| shop.of(pack)[:available] }
    end

    def initialize(level:, day:, eras:, packs:, challenges: 0, characters: [], missions: [], codes: [], kept: [])
      @level = level
      @day = day
      @eras = eras
      @packs = packs
      @characters = characters
      @challenges = challenges
      @missions = missions
      @codes = codes
      @kept = kept
    end

    def of(pack) = @kept.intersect?([ pack.name, *pack.sources ]) ? OPEN : call(pack.availability)

    def call(rule)
      parts = Pack.rules(rule).map { |each| check(each) }
      return OPEN if parts.any? { |part| part[:available] }

      { available: false, hint: hint(parts), progress: parts.filter_map { |part| part[:progress] }.max }
    end

    private


    def check(rule)
      case rule["regra"]
      when "sempre" then { available: true }
      when "dia" then by_day(rule["dia"], rule["nivel_libera"])
      when "nivel" then by_level(rule["nivel"])
      when "porcentagem_de_pacote" then percent(@packs.fetch(rule["pacote"]), rule["porcentagem"], "das cartas de #{Pack.title(rule['pacote'])}")
      when "porcentagem_da_epoca" then percent(@eras.fetch(rule["epoca"]), rule["porcentagem"], "das cartas do #{Card::ERA_NAMES.fetch(rule['epoca'])}")
      when "desafios" then by_challenges(rule["quantos"])
      when "vitoria" then { available: @characters.include?(rule["personagem"]), hint: "vença #{Characters::Roster.name_of(rule['personagem'])}" }
      when "missao" then { available: @missions.include?(rule["missao"]), hint: "conclua a missão #{Economy::Missions.name_of(rule['missao'])}" }
      else { available: @codes.include?(Code.unlock_key(rule["codigo"])), hint: "digite o código secreto na loja" }
      end
    end

    def by_day(day, level)
      { available: day == @day || @level >= level, hint: "volte #{ON_DAY.fetch(day)} ou chegue ao nível #{level}", progress: share(@level, level) }
    end

    def by_level(level) = { available: @level >= level, hint: "chegue ao nível #{level}", progress: share(@level, level) }

    def by_challenges(needed)
      { available: @challenges >= needed, hint: "conclua #{needed} desafios (você tem #{@challenges})", progress: share(@challenges, needed) }
    end

    def percent(progress, needed, what)
      have = progress[:owned] * 100 / [ progress[:cards], 1 ].max
      { available: progress[:owned] * 100 >= progress[:cards] * needed,
        hint: "tenha #{needed}% #{what} (você tem #{have}%)", progress: share(have, needed) }
    end

    def share(have, needed) = [ have * 100 / needed, 99 ].min

    def hint(parts)
      "#{parts.pluck(:hint).join(', ou ')}.".upcase_first
    end
  end
end
