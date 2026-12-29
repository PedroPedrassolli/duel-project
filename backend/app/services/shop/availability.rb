module Shop
  class Availability
    DAYS = %w[domingo segunda terca quarta quinta sexta sabado].freeze
    ON_DAY = { "domingo" => "num domingo", "segunda" => "numa segunda", "terca" => "numa terça", "quarta" => "numa quarta",
               "quinta" => "numa quinta", "sexta" => "numa sexta", "sabado" => "num sábado" }.freeze

    OPEN = { available: true, hint: nil, progress: nil }.freeze

    def self.for(user)
      progress = Collections::Progress.new(user)
      names = Pack.pluck(:id, :name).to_h
      new(level: user.level, day: DAYS[Time.current.wday], total: progress.first_eras,
          packs: progress.packs.to_h { |pack| [ names.fetch(pack[:id]), pack ] }, rules: Pack.pluck(:name, :availability).to_h,
          characters: user.character_wins.pluck(:character), challenges: user.user_challenges.count,
          missions: user.mission_completions.where(period: Economy::Missions::ONCE).pluck(:mission), codes: user.code_unlocks.pluck(:code),
          kept: user.kept_pack_ids)
    end

    def self.opened_by_level(user, before)
      now = self.for(user)
      earlier = now.at(level: before)
      Pack.on_sale.order(:position, :id).select { |pack| now.of(pack)[:available] && !earlier.of(pack)[:available] }.map(&:title)
    end

    def initialize(level:, day:, total:, packs:, rules: {}, challenges: 0, characters: [], missions: [], codes: [], kept: [])
      @level = level
      @day = day
      @total = total
      @packs = packs
      @rules = rules
      @characters = characters
      @challenges = challenges
      @missions = missions
      @codes = codes
      @kept = kept
    end

    def at(level: @level, day: @day) = dup.tap { |shop| shop.level, shop.day = level, day }

    def of(pack)
      return OPEN if @kept.include?(pack.id)

      state = call(pack.availability)
      return state if state[:available]

      @rules.values_at(*pack.sources).compact.map { |rule| call(rule) }.find { |other| other[:available] } || state
    end

    def call(rule)
      parts = rules(rule).map { |each| check(each) }
      return OPEN if parts.any? { |part| part[:available] }

      { available: false, hint: hint(parts), progress: parts.filter_map { |part| part[:progress] }.max }
    end

    protected

    attr_writer :level, :day

    private

    def rules(rule) = rule["regra"] == "qualquer" ? rule["regras"] : [ rule ]

    def check(rule)
      case rule["regra"]
      when "sempre" then { available: true }
      when "dia" then by_day(rule["dia"], rule["nivel_libera"])
      when "nivel" then by_level(rule["nivel"])
      when "porcentagem_de_pacote" then percent(@packs.fetch(rule["pacote"]), rule["porcentagem"], "das cartas de #{Pack.title(rule['pacote'])}")
      when "porcentagem_do_total" then percent(@total, rule["porcentagem"], "de todas as cartas de DM e GX")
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
