class Article
  module ReadingAid
    # 書いている途中か、いまの本文から書き終えていれば、それを返す。
    class Writer
      def self.call(...)
        new(...).call
      end

      def initialize(article, kind)
        @article = article
        @kind = kind
      end

      def call
        @article.with_lock do
          body = @article.content&.displayed_body
          raise ArgumentError, "この記事には作れません" unless @kind.available?(body)

          aid = @article.reading_aids.find_by(kind: @kind.name)
          next aid if aid&.written_from?(body) && !aid.failure

          aid&.destroy!
          create(body)
        end
      end

      private

      def create(body)
        raise ArgumentError, @kind.exhausted_message if @kind.remaining_count.zero?

        @article.reading_aids.create!(kind: @kind.name, source_digest: ArticleReadingAid.digest_of(body))
                .tap { |aid| RunJob.perform_later(aid.id) }
      end
    end
  end
end
