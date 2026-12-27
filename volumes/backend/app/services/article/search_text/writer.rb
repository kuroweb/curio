class Article
  module SearchText
    class Writer
      def self.call(...)
        new(...).call
      end

      def initialize(article)
        @article = article
      end

      # 情報源の取得と記事のページの取得が重なっても、後から書く方が両方の結果を読めるよう、行をロックしてから読む。
      def call
        ArticleSearchText.transaction do
          id = ArticleSearchText.create_with(body: "").find_or_create_by!(article_id: @article.id).id
          ArticleSearchText.lock.find(id).update!(body: Normalizer.call(source_text))
        end
      end

      private

      def source_text
        Article.where(id: @article.id).left_joins(:preview, :content, :digest)
               .pick("articles.title", "article_previews.excerpt", "article_contents.body", "article_digests.title",
                     "article_digests.summary").compact.join("\n")
      end
    end
  end
end
