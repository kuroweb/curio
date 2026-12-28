class Article
  module BodyImage
    class Enqueuer
      CANDIDATE_LIMIT = 300
      MAX_ATTEMPTS = 2
      RETRY_INTERVAL = 1.hour

      def self.call(...)
        new(...).call
      end

      # 情報源と記事のページの取得を待たせないよう、1回の振り分けでは、同じ相手サイトに1つしか入れない。
      def call
        candidates.group_by { |image| Site.host_of(image.url) }.each_value { |images| enqueue(images.first) }
      end

      private

      def candidates
        ArticleImage.due.joins(:article).merge(Article.newest_first).order(:id).limit(CANDIDATE_LIMIT)
      end

      # worker ごと落ちても繰り返さないよう、先に回数を数える。
      def enqueue(image)
        image.with_lock do
          next if image.next_fetch_at.nil? || image.next_fetch_at.future?

          attempt_count = image.attempt_count + 1
          image.update!(attempt_count:, next_fetch_at: (RETRY_INTERVAL.from_now if attempt_count < MAX_ATTEMPTS))
          SyncJob.perform_later(image.id)
        end
      rescue ActiveRecord::RecordNotFound
        nil
      end
    end
  end
end
