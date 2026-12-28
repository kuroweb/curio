class Source
  class Remover
    def self.call(...)
      new(...).call
    end

    def initialize(source)
      @source = source
    end

    def call
      @source.with_lock do
        lock_articles
        delete_articles(Article.only_in_source(@source.id).ids)
        [Entry, FetchResult, FetchHistory].each { |model| model.where(source_id: @source.id).delete_all }
        @source.destroy!
      end
    end

    private

    # 記事ごとのロックでは、記事の保存や別の情報源の削除と重なったときに、デッドロックや消し残しが起きる。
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
