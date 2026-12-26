class Article
  module Preview
    class Filler
      BATCH_SIZE = 50

      def self.call(...)
        new(...).call
      end

      # 情報源の取得と逆の順で行を作るとデッドロックするので、1件ずつ確定する。
      def call
        Article.where.missing(:preview).order(id: :desc).limit(BATCH_SIZE).ids.each { |id| fill(id) }
      end

      private

      # 選んだ直後に、情報源と一緒に消された記事は除く。
      def fill(id)
        Article.transaction do
          article = Article.lock("FOR KEY SHARE").find_by(id:)
          Writer.call(article, body: article.content&.body, image_url: nil) if article
        end
      end
    end
  end
end
