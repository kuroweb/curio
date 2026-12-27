class Article
  module Search
    class EditionArchive
      PAGE_SIZE = 50
      CURSOR = /\A\d{4}-\d{2}-\d{2}\z/

      Summary = Data.define(:issued_on, :headline)
      Page = Data.define(:editions, :next_cursor)

      def self.call(...)
        new(...).call
      end

      def initialize(cursor: nil)
        @cursor = cursor
      end

      def call
        editions = scope.newest_first.limit(PAGE_SIZE + 1).to_a
        shown = editions.first(PAGE_SIZE)
        Page.new(editions: summarize(shown), next_cursor: (shown.last.issued_on.iso8601 if editions.size > PAGE_SIZE))
      end

      private

      def scope
        @cursor ? ::Edition.published.where(issued_on: ...parse_cursor) : ::Edition.published
      end

      def parse_cursor
        raise ArgumentError unless CURSOR.match?(@cursor)

        Date.iso8601(@cursor)
      rescue ArgumentError
        raise ArgumentError, "続きの位置の指定が正しくありません"
      end

      def summarize(editions)
        headlines = EditionTopic.with_articles.where(edition_id: editions).order(:edition_id, :position)
                                .select("DISTINCT ON (edition_id) edition_id, headline").to_h do |topic|
          [topic.edition_id, topic.headline]
        end
        editions.map { |edition| Summary.new(issued_on: edition.issued_on, headline: headlines[edition.id]) }
      end
    end
  end
end
