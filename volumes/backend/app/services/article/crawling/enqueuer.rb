class Article
  module Crawling
    class Enqueuer
      CANDIDATE_LIMIT = 300
      MAX_ATTEMPTS = 2
      RETRY_INTERVAL = 1.hour

      def self.call(...)
        new(...).call
      end

      # 情報源の取得を待たせないよう、1回の振り分けでは、同じ相手サイトに1つしか入れない。
      def call
        candidates.group_by { |preview| host_of(preview) }.each do |host, previews|
          host ? enqueue(previews.first) : previews.each { |preview| preview.update!(next_fetch_at: nil) }
        end
      end

      private

      def candidates
        ArticlePreview.due.joins(:article).merge(Article.newest_first).limit(CANDIDATE_LIMIT)
                      .preload(article: [:content, { entries: :source }])
      end

      def host_of(preview)
        Site.host_of(Source::FeedUrl.call(preview.target_url, max_length: Source::Crawling::ImageUrl::MAX_LENGTH))
      rescue ArgumentError
        nil
      end

      # worker ごと落ちる画像や、失敗を記録できない止まり方でも繰り返さないよう、先に回数を数える。
      def enqueue(preview)
        preview.with_lock do
          next if preview.next_fetch_at.nil? || preview.next_fetch_at.future?

          attempt_count = preview.attempt_count + 1
          next_fetch_at = RETRY_INTERVAL.from_now if attempt_count < max_attempts(preview)
          preview.update!(attempt_count:, next_fetch_at:)
          SyncPreviewJob.perform_later(preview.id)
        end
      rescue ActiveRecord::RecordNotFound
        nil
      end

      # 消されたポストや、読めなくなった入口に、繰り返し取りに行かない。
      def max_attempts(preview)
        preview.page_needed? && preview.article.x_post? ? 1 : MAX_ATTEMPTS
      end
    end
  end
end
