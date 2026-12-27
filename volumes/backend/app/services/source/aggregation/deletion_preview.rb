class Source
  module Aggregation
    class DeletionPreview
      def self.call(...)
        new(...).call
      end

      def initialize(source)
        @source = source
      end

      def call
        deleted_articles = Article.only_in_source(@source.id)
        deleted_article_count = deleted_articles.count
        { deleted_article_count:, deleted_saved_article_count: deleted_articles.saved.count,
          kept_article_count: Article.in_source(@source.id).count - deleted_article_count }
      end
    end
  end
end
