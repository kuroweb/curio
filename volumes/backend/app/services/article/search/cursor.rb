class Article
  module Search
    # 件数で数えると、読み進める間に記事が増減したときに、抜けや重なりが出る。
    class Cursor
      FORMAT = /\A(?<time>[\d-]{10}T[\d:]{8}\.\d{6}Z)_(?<id>\d{1,18})\z/

      def self.build(time, id)
        "#{time.utc.iso8601(6)}_#{id}"
      end

      def self.parse(value)
        cursor = FORMAT.match(value) || raise(ArgumentError)
        [Time.iso8601(cursor[:time]), cursor[:id].to_i]
      rescue ArgumentError
        raise ArgumentError, "続きの位置の指定が正しくありません"
      end
    end
  end
end
