class ExcludedSite
  module Aggregation
    class DeletionPreview
      def self.call(...)
        new(...).call
      end

      def initialize(domain)
        @domain = Domain.call(domain)
      end

      def call
        raise ArgumentError, "#{@domain} はすでに除外しています" if ExcludedSite.exists?(domain: @domain)

        articles = Article.in_domain(@domain)
        { domain: @domain, deleted_article_count: articles.count, deleted_saved_article_count: articles.saved.count }
      end
    end
  end
end
