class Article
  module Edition
    class CandidateSelector
      SIZE = 60

      Selection = Data.define(:articles, :omitted_ids)

      def self.call(...)
        new(...).call
      end

      # 多すぎる日は、1つの情報源で埋まらないよう、情報源ごとに新しいものから順番に取る。
      def call
        ids = ranked_ids
        articles = Article.where(id: ids.first(SIZE)).order(:posted_at, :id)
                          .preload(:content, :preview, entries: :source)
        Selection.new(articles: articles.to_a, omitted_ids: ids.drop(SIZE))
      end

      private

      def ranked_ids
        ranked.sort_by { |article| [article.source_rank, -article.posted_at.to_f, -article.id] }.map(&:id).uniq
      end

      def ranked
        order = "PARTITION BY entries.source_id ORDER BY articles.posted_at DESC, articles.id DESC"
        Article.recent.where.not(id: EditionArticle.select(:article_id)).joins(:entries)
               .select(:id, :posted_at, "ROW_NUMBER() OVER (#{order}) AS source_rank")
      end
    end
  end
end
