class Article
  module DigestBatch
    class CandidateSelector
      SIZE = 30
      MAX_ATTEMPTS = 5
      KANA = "[ぁ-ゖァ-ヺ]".freeze

      def self.call(...)
        new(...).call
      end

      # 失敗を繰り返す記事が新しい記事を待たせないよう、渡した回数の少ない順に選ぶ。
      def call
        undigested = choose(Article.recent.where(article_digests: { finished_at: nil }), SIZE)
        undigested + choose(digested_without_labels, SIZE - undigested.size)
      end

      private

      # 古い記事にだけ付いた分野は上限に数えないので、数える期間の記事に限る。
      def digested_without_labels
        Article.where(posted_at: Field::ACTIVE_PERIOD.ago..).where.not(article_digests: { finished_at: nil })
               .where(article_digests: { labeled_at: nil })
      end

      def choose(articles, size)
        articles.left_joins(:digest, :preview, :content)
                .where("COALESCE(article_digests.attempt_count, 0) < ?", MAX_ATTEMPTS)
                .where("article_contents.id IS NOT NULL OR article_previews.excerpt IS NOT NULL OR articles.title !~ ?",
                       KANA)
                .where.not(id: waiting_for_page)
                .order(Arel.sql("COALESCE(article_digests.attempt_count, 0)"), posted_at: :desc, id: :desc)
                .limit(size).preload(:content, :preview, :digest).to_a
      end

      # 記事のページを読む前にまとめると、短い RSS の文章だけの要点が残る。取得中と再試行を待つ間は、次の時刻が先にある。
      def waiting_for_page
        incomplete = ArticlePreview.where(excerpt: nil).or(ArticlePreview.where(image_url: nil))
        ArticlePreview.due.unscope(where: :next_fetch_at).where.not(next_fetch_at: nil)
                      .where(page_read_at: nil).merge(incomplete).select(:article_id)
      end
    end
  end
end
