class Article
  module Search
    class Timeline
      PAGE_SIZE = 50
      RECENT_SIZE = 1500
      MAX_QUERY_LENGTH = 100
      SOURCE_ID = /\A\d{1,18}\z/
      CURSOR = /\A(?<posted_at>[\d-]{10}T[\d:]{8}\.\d{6}Z)_(?<id>\d{1,18})\z/

      Page = Data.define(:articles, :next_cursor)

      def self.call(...)
        new(...).call
      end

      def initialize(source_id: nil, unread: false, query: nil, cursor: nil)
        @source_id = source_id
        @unread = unread
        @query = query.to_s
        @cursor = cursor
      end

      def call
        articles = words.empty? ? first_page(scope) : search
        next_cursor = build_cursor(articles[PAGE_SIZE - 1]) if articles.size > PAGE_SIZE
        Page.new(articles: articles.first(PAGE_SIZE), next_cursor:)
      end

      private

      def first_page(articles)
        articles.newest_first.preload(:preview, :thumbnail, entries: :source).limit(PAGE_SIZE + 1).to_a
      end

      # 索引は、言葉を含む記事をすべて読むので、多くの記事が含む言葉では遅い。先に新しい記事だけを順に調べる。
      def search
        recent = first_page(Article.from(scope.newest_first.limit(RECENT_SIZE), :articles).where(containing_words))
        return recent if recent.size > PAGE_SIZE

        first_page(scope.where(id: ArticleSearchText.containing(words).select(:article_id)))
      end

      # OFFSET がないと、PostgreSQL は結合に書き換え、全件の本文を読むことがある。
      def containing_words
        ArticleSearchText.containing(words).where("article_search_texts.article_id = articles.id").offset(0).arel.exists
      end

      def words
        @words ||= parse_words
      end

      def parse_words
        raise ArgumentError, "探す言葉は#{MAX_QUERY_LENGTH}文字までにしてください" if @query.length > MAX_QUERY_LENGTH

        @query.unicode_normalize(:nfkc).split.map { |word| SearchText::Normalizer.call(word) }
      end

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
