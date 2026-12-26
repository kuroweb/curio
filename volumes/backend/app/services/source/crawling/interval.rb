class Source
  module Crawling
    class Interval
      MIN = 30.minutes
      MAX = 24.hours
      MAX_AFTER_FAILURES = 7.days
      SAMPLE_SIZE = 20
      # 公開日は未来や不明のことがあるので、初めて見た日時を上限にする。
      POSTED_AT = Arel.sql("LEAST(COALESCE(published_at, first_seen_at), first_seen_at)")

      def self.call(...)
        new(...).call
      end

      def initialize(source)
        @source = source
      end

      def call
        [base * (2**[@source.failure_count - 1, 0].max), MAX_AFTER_FAILURES].min
      end

      private

      def base
        @source.fetch_interval_minutes&.minutes || automatic
      end

      def automatic
        posted_times = @source.entries.order(POSTED_AT.desc).limit(SAMPLE_SIZE).pluck(POSTED_AT)
        # 初めての取得が失敗したときに、再試行まで長く待たせない。
        return MIN if posted_times.empty?

        average_gap = (Time.current - posted_times.last) / posted_times.size
        (average_gap / 2).seconds.clamp(MIN, MAX)
      end
    end
  end
end
