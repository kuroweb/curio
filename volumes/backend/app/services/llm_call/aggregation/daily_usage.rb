class LlmCall
  module Aggregation
    class DailyUsage
      DAYS = 7
      DATE = Arel.sql("(created_at AT TIME ZONE '#{Edition::TIME_ZONE}')::date")

      def self.call(...)
        new(...).call
      end

      def call
        dates = (0...DAYS).map { |n| Edition.today - n }
        purposes = purposes_by_date(dates.last)
        dates.map { |date| daily_usage(date, purposes.fetch(date, [])) }
      end

      private

      def purposes_by_date(first_date)
        rows = LlmCall.where(created_at: first_date.in_time_zone(Edition::TIME_ZONE)..)
                      .group(DATE, :purpose)
                      .pluck(DATE, :purpose, Arel.sql("COUNT(*)"), Arel.sql("COALESCE(SUM(cost_usd), 0)"))
        rows.group_by(&:first).transform_values do |values|
          values.map { |_, purpose, call_count, cost_usd| { purpose:, call_count:, cost_usd: } }
        end
      end

      # BigDecimal のまま返すと、JSON では文字列になる。
      def daily_usage(date, purposes)
        { date:, call_count: purposes.sum { |usage| usage[:call_count] },
          cost_usd: purposes.sum { |usage| usage[:cost_usd] }.to_f,
          purposes: purposes.sort_by { |usage| [-usage[:cost_usd], usage[:purpose]] }
                            .map { |usage| usage.merge(cost_usd: usage[:cost_usd].to_f) } }
      end
    end
  end
end
