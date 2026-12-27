class Article
  module DigestBatch
    class Writer
      def self.call(...)
        new(...).call
      end

      def initialize(items)
        @items = items
      end

      # 情報源の取得と逆の順で行を書くとデッドロックするので、1件ずつ確定する。
      def call
        @fields = FieldRegistry.call(@items)
        @items.each { |item| write(item) }
      end

      private

      # LLM を待つ間に、情報源と一緒に消された記事は除く。
      def write(item)
        Article.transaction do
          article = Article.lock("FOR KEY SHARE").find_by(id: item.article_id)
          next unless article

          write_digest(article, item) unless article.digest.finished_at
          write_labels(article, item)
        end
      end

      def write_digest(article, item)
        article.digest.update!(title: item.title, summary: item.summary, finished_at: Time.current)
        SearchText::Writer.call(article)
      end

      def write_labels(article, item)
        article.digest.update!(kind: item.kind, labeled_at: Time.current)
        ArticleField.where(article:).delete_all
        fields = @fields.values_at(*item.fields.map { |name| Field.normalize(name) }).compact
        fields.each.with_index(1) { |field, position| ArticleField.create!(article:, field:, position:) }
      end
    end
  end
end
