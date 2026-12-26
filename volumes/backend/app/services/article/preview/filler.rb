class Article
  module Preview
    class Filler
      BATCH_SIZE = 50

      def self.call(...)
        new(...).call
      end

      # 選んだ直後に、情報源と一緒に消された記事は除かれる。
      def call
        Article.transaction do
          articles = Article.where.missing(:preview).order(id: :desc).limit(BATCH_SIZE)
          articles.lock("FOR KEY SHARE OF articles").preload(:content).each do |article|
            Writer.call(article, body: article.content&.body, image_url: nil)
          end
        end
      end
    end
  end
end
