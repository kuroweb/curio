class Article
  module Search
    class Timeline
      PAGE_SIZE = 50
      RECENT_SIZE = 1500
      MAX_QUERY_LENGTH = 100
      SOURCE_ID = /\A\d{1,18}\z/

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
        next_cursor = Cursor.build(*articles[PAGE_SIZE - 1].values_at(:posted_at, :id)) if articles.size > PAGE_SIZE
        Page.new(articles: articles.first(PAGE_SIZE), next_cursor:)
      end

      private

      def first_page(articles)
        articles.newest_first.preload(:preview, :digest, :thumbnail, entries: :source).limit(PAGE_SIZE + 1).to_a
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
        articles = articles.where("(posted_at, articles.id) < (?, ?)", *Cursor.parse(@cursor)) if @cursor
        articles
      end

      def parse_source_id
        raise ArgumentError, "情報源の指定が正しくありません" unless SOURCE_ID.match?(@source_id)

        @source_id.to_i
      end
    end
  end
end
