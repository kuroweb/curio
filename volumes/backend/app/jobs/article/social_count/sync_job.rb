class Article
  module SocialCount
    # 取れなければ次の予定で取り直すので、ジョブとしては再試行しない。
    class SyncJob < ApplicationJob
      queue_as :fetch
      # 取りに行っている間に、情報源と一緒に記事が消された。
      discard_on ActiveRecord::RecordNotFound
      limits_concurrency key: ->(id) { Endpoint::BY_KIND.fetch(ArticleSocialCount.find(id).kind).host },
                         group: "Site", duration: 2.minutes

      def perform(social_count_id)
        syncer = Syncer.new(ArticleSocialCount.find(social_count_id))
        syncer.call
      rescue Site::Reservation::UnavailableError => e
        syncer.postpone(e.turn_at || e.available_at)
      end
    end
  end
end
