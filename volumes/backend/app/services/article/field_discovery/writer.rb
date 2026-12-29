class Article
  module FieldDiscovery
    class Writer
      def self.call(...)
        new(...).call
      end

      def initialize(items)
        @items = items
      end

      def call
        @fields = DigestBatch::FieldRegistry.call(@items)
        @items.each { |item| write(item) }
      end

      private

      # LLM を待つ間に、情報源と一緒に消された記事は除く。
      def write(item)
        Article.transaction do
          article = Article.lock("FOR KEY SHARE").find_by(id: item.article_id)
          DigestBatch::FieldLabeler.call(article, item.fields, registered: @fields) if article
        end
      end
    end
  end
end
