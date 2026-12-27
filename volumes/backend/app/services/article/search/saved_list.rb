class Article
  module Search
    class SavedList
      PAGE_SIZE = 50

      Page = Data.define(:articles, :next_cursor)

      def self.call(...)
        new(...).call
      end

      def initialize(cursor: nil)
        @cursor = cursor
      end

      def call
        articles = scope.order(saved_at: :desc, id: :desc).preload(:preview, :digest, :thumbnail, entries: :source)
                        .limit(PAGE_SIZE + 1).to_a
        shown = articles.first(PAGE_SIZE)
        next_cursor = Cursor.build(shown.last.saved_at, shown.last.id) if articles.size > PAGE_SIZE
        Page.new(articles: shown, next_cursor:)
      end

      private

      def scope
        return Article.saved unless @cursor

        Article.saved.where("(saved_at, articles.id) < (?, ?)", *Cursor.parse(@cursor))
      end
    end
  end
end
