module Economy
  module AntiFarm
    module_function

    def apply(subtotal, short:, earned_today:)
      rules = GameSettings.anti_farm
      cuts = []
      total = subtotal
      cut = lambda do |key, label, value|
        cuts << { key:, label:, dp: value - total } if value < total
        total = [ value, total ].min
      end
      cut.call("short", "Duelo curto (menos de #{short_rule(rules, ' ou de ')})", rules["short_dp"]) if short
      cap = rules["daily_cap"]
      cut.call("daily_cap", "Teto de #{cap.to_fs(:delimited, delimiter: '.')} DP por dia em duelos", [ cap - earned_today, 0 ].max)
      { total:, cuts: }
    end

    def short?(match)
      return true if quit?(match)

      rules = GameSettings.anti_farm
      match.turn < rules["short_turns"] || (match.finished_at - match.started_at) < rules["short_minutes"].minutes
    end

    def quit?(match) = match.bot.present? && match.winner_team == match.bot.team && %w[surrender timeout].include?(match.finish_reason)

    def daily_hint
      rule = short_rule(GameSettings.anti_farm, " e ")
      counted = rule.empty? ? "Contam todos os duelos do dia" : "Contam os duelos do dia com pelo menos #{rule}"
      "#{counted}. Missões novas à meia-noite (horário de Brasília)."
    end

    def mission_hint
      rule = short_rule(GameSettings.anti_farm, " e ")
      rule.empty? ? "Conta a vitória de todo duelo." : "Conta a vitória de todo duelo com pelo menos #{rule}."
    end

    def short_rule(rules, separator)
      [ amount(rules["short_turns"], "turno"), amount(rules["short_minutes"], "minuto") ].compact.join(separator)
    end

    def amount(number, word) = ("#{number} #{word}#{'s' unless number == 1}" if number.positive?)
  end
end
