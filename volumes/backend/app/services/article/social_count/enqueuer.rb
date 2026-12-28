class Article
  module SocialCount
    class Enqueuer
      REFRESH_INTERVAL = 1.day
      # 毎分の同じ時刻に動く記事のページの取得と重なると、相手サイトの間隔を先に使い、ページの取得を次の1分まで待たせる。
      DELAY = 30.seconds

      def self.call(...)
        new(...).call
      end

      # 1回の振り分けでは、同じ相手サイトに1つしか入れない。
      def call
        Endpoint::BY_KIND.each_key { |kind| enqueue_next(kind) }
      end

      private

      # まだ数のない記事を先にする。
      def enqueue_next(kind)
        uncounted_first = ArticleSocialCount.arel_table[:counted_at].asc.nulls_first
        enqueue(ArticleSocialCount.due.where(kind:).order(uncounted_first, :next_fetch_at, :id).first)
      end

      # 取れなくても次の回まで繰り返さないよう、先に次の予定を決める。
      def enqueue(social_count)
        social_count&.with_lock do
          next if social_count.next_fetch_at.nil? || social_count.next_fetch_at.future?

          social_count.update!(next_fetch_at: next_fetch_at(social_count.article))
          SyncJob.set(wait: DELAY).perform_later(social_count.id)
        end
      rescue ActiveRecord::RecordNotFound
        nil
      end

      def next_fetch_at(article)
        time = REFRESH_INTERVAL.from_now
        time if time <= article.first_seen_at + ArticleSocialCount::REFRESH_PERIOD
      end
    end
  end
end
