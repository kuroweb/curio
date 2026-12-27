class Article
  module Search
    class EditionArchive
      PAGE_SIZE = 50
      TOPIC_SIZE = 5
      CURSOR = /\A\d{4}-\d{2}-\d{2}\z/

      Summary = Data.define(:issued_on, :topics, :lead_article)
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
        topics = topics_of(editions)
        lead_articles = lead_articles_of(topics.values.map(&:first))
        editions.map do |edition|
          shown = topics.fetch(edition.id, []).first(TOPIC_SIZE)
          Summary.new(issued_on: edition.issued_on, topics: shown, lead_article: lead_articles[shown.first&.id])
        end
      end

      def topics_of(editions)
        EditionTopic.with_articles.where(edition_id: editions).order(:position)
                    .select(:id, :edition_id, :section, :headline).group_by(&:edition_id)
      end

      def lead_articles_of(topics)
        links = EditionArticle.where(edition_topic_id: topics).order(:edition_topic_id, :position)
                              .select("DISTINCT ON (edition_topic_id) edition_topic_id, article_id")
        links.preload(article: [:preview, :digest, :thumbnail, { entries: :source }])
             .to_h { |link| [link.edition_topic_id, link.article] }
      end
    end
  end
end
