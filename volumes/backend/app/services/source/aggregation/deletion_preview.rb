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
        deleted_article_count = Article.only_in_source(@source.id).count
        { deleted_article_count:, kept_article_count: Article.in_source(@source.id).count - deleted_article_count }
      end
    end
  end
end
