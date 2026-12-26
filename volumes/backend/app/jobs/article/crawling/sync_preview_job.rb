class Article
  module Crawling
    # 取れなければ次の時刻に振り分けが入れ直すので、ジョブとしては再試行しない。
    class SyncPreviewJob < ApplicationJob
      TIME_LIMIT = 60.seconds

      queue_as :fetch
      # 取りに行っている間に、情報源と一緒に記事が消された。
      discard_on ActiveRecord::RecordNotFound
      limits_concurrency key: ->(id) { Site.host_of(ArticlePreview.find(id).target_url) },
                         group: "Site", duration: 2.minutes

      def perform(preview_id)
        syncer = Syncer.new(ArticlePreview.find(preview_id))
        Timeout.timeout(TIME_LIMIT) { syncer.call }
      rescue Site::Reservation::UnavailableError => e
        syncer.postpone(e.turn_at || e.available_at)
      end
    end
  end
end
