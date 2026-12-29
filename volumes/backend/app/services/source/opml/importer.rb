class Source
  module Opml
    class Importer
      # type は省かれることがある。FreshRSS は、RSS でない取得元も xmlUrl に書き、type で区別する。
      FEED_TYPE = /\A(rss|atom|\z)/i

      def self.call(...)
        new(...).call
      end

      def initialize(opml)
        @opml = opml
      end

      # 途中で止まっても、登録済みの URL は飛ばすので、同じファイルで続きから取り込める。
      def call
        feeds = Parser.call(@opml)
        skipped = feeds.filter_map do |feed|
          reason = import(feed)
          { name: feed.name, url: feed.url, reason: } if reason
        end
        { imported_count: feeds.size - skipped.size, skipped: }
      end

      private

      # 飛ばしたときだけ、理由を返す。
      def import(feed)
        return "RSS か Atom のフィードではありません" unless FEED_TYPE.match?(feed.type.to_s)

        Writer.call(Source.new, name: feed.name, url: feed.url)
        nil
      rescue ArgumentError => e
        e.message
      rescue ActiveRecord::RecordNotUnique
        "すでに登録されています"
      end
    end
  end
end
