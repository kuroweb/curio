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
        @items.each { |item| write(item) }
      end

      private

      # LLM を待つ間に、情報源と一緒に消された記事は除く。
      def write(item)
        Article.transaction do
          article = Article.lock("FOR KEY SHARE").find_by(id: item.article_id)
          next unless article

          article.digest.update!(title: item.title, summary: item.summary, finished_at: Time.current)
          SearchText::Writer.call(article)
        end
      end
    end
  end
end
