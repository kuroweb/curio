class Article
  module Search
    class Timeline
      PAGE_SIZE = 50
      SOURCE_ID = /\A\d{1,18}\z/
      CURSOR = /\A(?<posted_at>[\d-]{10}T[\d:]{8}\.\d{6}Z)_(?<id>\d{1,18})\z/

      Page = Data.define(:articles, :next_cursor)

      def self.call(...)
        new(...).call
      end

      def initialize(source_id: nil, unread: false, cursor: nil)
        @source_id = source_id
        @unread = unread
        @cursor = cursor
      end

      def call
        articles = scope.newest_first.preload(:preview, :thumbnail, entries: :source).limit(PAGE_SIZE + 1).to_a
        next_cursor = build_cursor(articles[PAGE_SIZE - 1]) if articles.size > PAGE_SIZE
        Page.new(articles: articles.first(PAGE_SIZE), next_cursor:)
      end

      private

      def scope
        articles = @unread ? Article.unread : Article.all
        articles = articles.in_source(parse_source_id) if @source_id
        articles = articles.where("(posted_at, articles.id) < (?, ?)", *parse_cursor) if @cursor
        articles
      end

      def parse_source_id
        raise ArgumentError, "情報源の指定が正しくありません" unless SOURCE_ID.match?(@source_id)

        @source_id.to_i
      end

      def parse_cursor
        cursor = CURSOR.match(@cursor) || raise(ArgumentError)
        [Time.iso8601(cursor[:posted_at]), cursor[:id].to_i]
      rescue ArgumentError
        raise ArgumentError, "続きの位置の指定が正しくありません"
      end

      # 件数で数えると、読み進める間に記事が増減したときに、抜けや重なりが出る。
      def build_cursor(article)
        "#{article.posted_at.utc.iso8601(6)}_#{article.id}"
      end
    end
  end
end
