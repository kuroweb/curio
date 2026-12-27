class Article
  module DigestBatch
    class CandidateSelector
      SIZE = 30
      MAX_ATTEMPTS = 5

      def self.call(...)
        new(...).call
      end

      # 失敗を繰り返す記事が新しい記事を待たせないよう、渡した回数の少ない順に選ぶ。
      def call
        Article.recent.left_joins(:digest, :preview, :content)
               .where(article_digests: { finished_at: nil })
               .where("COALESCE(article_digests.attempt_count, 0) < ?", MAX_ATTEMPTS)
               .where("article_contents.id IS NOT NULL OR article_previews.excerpt IS NOT NULL")
               .where.not(id: waiting_for_page)
               .order(Arel.sql("COALESCE(article_digests.attempt_count, 0)"), posted_at: :desc, id: :desc)
               .limit(SIZE).preload(:content, :preview).to_a
      end

      private

      # 記事のページを読む前にまとめると、短い RSS の文章だけの要点が残る。
      def waiting_for_page
        ArticlePreview.due.where(page_read_at: nil).select(:article_id)
      end
    end
  end
end
