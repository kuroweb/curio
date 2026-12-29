class Source
  module Crawling
    class Interval
      MIN = 30.minutes
      MAX = 24.hours
      MAX_AFTER_FAILURES = 7.days
      SAMPLE_SIZE = 20
      HOUR_BEFORE_EDITION = Edition::OPENING_HOUR - 1
      # Qiita のトレンドは5時に更新されるが、フィードに載るまで10分前後かかる。
      TRENDING_DELAY = 20.minutes
      # 公開日は未来や不明のことがあるので、初めて見た日時を上限にする。
      POSTED_AT = Arel.sql("LEAST(COALESCE(published_at, first_seen_at), first_seen_at)")

      def self.call(...)
        new(...).call
      end

      def initialize(source, from: Time.current)
        @source = source
        @from = from
      end

      def call
        interval = base
        return [interval * (2**(@source.failure_count - 1)), MAX_AFTER_FAILURES].min if @source.failure_count.positive?
        # 朝の時刻の直前に取得すると、間隔を空けるために次の取得が遅れ、その朝の記事に要点が付かない。
        return limit if @source.trending? && limit - interval <= MIN

        [interval, limit].min
      end

      private

      # 紙面を組む前に取得を済ませる。
      def limit
        fetch_at = @from.in_time_zone(::Edition::TIME_ZONE).change(hour: HOUR_BEFORE_EDITION)
        fetch_at += TRENDING_DELAY if @source.trending?
        fetch_at += 1.day if fetch_at <= @from
        [(fetch_at - @from).ceil, MIN].max
      end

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
