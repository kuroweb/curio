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
          next unless article

          fields = @fields.values_at(*item.fields.map { |name| Field.normalize(name) }).compact
          fields.each.with_index(1) { |field, position| ArticleField.create!(article:, field:, position:) }
        end
      end
    end
  end
end
