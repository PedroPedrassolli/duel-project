module WebVitals
  module Summary
    P75 = (WebVital::METRICS + WebVital::PARTS).to_h { |column| [ column, "percentile_cont(0.75) WITHIN GROUP (ORDER BY #{column})" ] }.freeze
    COUNTS = WebVital::METRICS.to_h { |metric| [ metric, "count(#{metric})" ] }.freeze
    NAVIGATIONS = WebVital::NAVIGATIONS.map { |kind| "count(*) FILTER (WHERE navigation = '#{kind}')" }.freeze
    TARGETS = WebVital::TARGETS.map { |column| "mode() WITHIN GROUP (ORDER BY #{column})" }.freeze
    COLUMNS = [ *WebVital::METRICS.flat_map { |metric| [ P75[metric], COUNTS[metric] ] }, *WebVital::PARTS.map { |part| P75[part] },
                *NAVIGATIONS, *TARGETS ].map { |sql| Arel.sql(sql) }.freeze

    module_function

    def call(days:, device: nil, now: Time.current)
      scope = WebVital.since(now - days.days)
      scope = scope.where(device:) if device
      scope.group(:route).order(Arel.sql("count(*) DESC"), :route)
           .pluck(:route, Arel.sql("count(*)"), *COLUMNS).map { |route, visits, *values| row(route, visits, values) }
    end

    def row(route, visits, values)
      metrics = WebVital::METRICS.to_h do |metric|
        p75, count = values.shift(2)
        [ metric, { p75: rounded(metric, p75), count: } ]
      end
      parts = WebVital::PARTS.to_h { |part| [ part, values.shift&.round ] }
      navigations = WebVital::NAVIGATIONS.zip(values.shift(WebVital::NAVIGATIONS.size)).to_h.select { |_kind, count| count.positive? }
      { route:, visits:, metrics:, parts:, navigations:, targets: WebVital::TARGETS.zip(values).to_h }
    end

    def rounded(metric, value)
      return if value.nil?

      metric == "cls" ? value.round(3) : value.round
    end
  end
end
