class Source
  module Crawling
    # 日付だけなら、その日の0時（UTC）とする。日本時間でも同じ日になる。
    class PublishedDate
      YEARS = (1970..2100)
      ISO8601 = /\A\d{4}-\d{2}-\d{2}([T ]\d{2}:\d{2}.*)?\z/
      YEAR_FIRST = %r{\A(\d{4})(?:年|[./-])(\d{1,2})(?:月|[./-])(\d{1,2})日?\z}
      MONTH = /(?:#{Date::ABBR_MONTHNAMES.compact.join('|')})[a-z]*\.?/
      MONTH_NAME = /\A(?:#{MONTH} \d{1,2},|\d{1,2} #{MONTH}) \d{4}\z/

      def self.call(...)
        new(...).call
      end

      def initialize(value)
        @value = value.to_s.squish
      end

      def call
        time = parse
        time if time && YEARS.cover?(time.year)
      end

      private

      # ほかの文字が付いていれば、公開日とは限らないので読まない。
      def parse
        case @value
        when ISO8601, MONTH_NAME then Time.zone.parse(@value)
        when YEAR_FIRST then Date.new(*Regexp.last_match.captures.map(&:to_i)).in_time_zone
        end
      rescue ArgumentError
        nil
      end
    end
  end
end
