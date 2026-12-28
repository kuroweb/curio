class Article
  class Remover
    def self.call(...)
      new(...).call
    end

    # articles は、ロックしたあとに読むので、読み込む前の relation で渡す。
    def initialize(articles)
      @articles = articles
    end

    def call
      Article.transaction do
        lock_articles
        delete_articles(@articles.ids)
      end
    end

    private

    # 記事ごとのロックでは、記事の保存や別の削除と重なったときに、デッドロックや消し残しが起きる。
    def lock_articles
      Article.connection.execute("LOCK TABLE articles IN EXCLUSIVE MODE")
    end

    def delete_articles(ids)
      Entry.where(article_id: ids).delete_all
      [ArticleContent, ArticlePreview, ArticleThumbnail, ArticleSearchText, ArticleDigest, ArticleField,
       ArticleReadingAid, ArticleImage, ArticleSocialCount].each do |model|
        model.where(article_id: ids).delete_all
      end
      Reaction.where(article_id: ids).delete_all
      EditionArticle.where(article_id: ids).delete_all
      Article.where(id: ids).delete_all
    end
  end
end
