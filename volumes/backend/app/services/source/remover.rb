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
        article_ids = lock_articles
        delete_articles(Article.where(id: article_ids).only_in_source(@source.id).ids)
        [Entry, FetchResult, FetchHistory].each { |model| model.where(source_id: @source.id).delete_all }
        @source.destroy!
      end
    end

    private

    # ほかの情報源にも載った記事までロックしないと、両方の情報源を同時に消したときに、掲載のない記事が残る。
    def lock_articles
      Article.in_source(@source.id).in_lock_order.lock.pluck(:id)
    end

    def delete_articles(ids)
      Entry.where(article_id: ids).delete_all
      ArticleContent.where(article_id: ids).delete_all
      Reaction.where(article_id: ids).delete_all
      DailyPick.where(article_id: ids).delete_all
      Article.where(id: ids).delete_all
    end
  end
end
