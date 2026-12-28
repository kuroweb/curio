class Article
  module BodyImage
    # 取れなければ次の時刻に振り分けが入れ直すので、ジョブとしては再試行しない。
    class SyncJob < ApplicationJob
      queue_as :fetch
      # 取りに行っている間に、情報源と一緒に記事が消された。
      discard_on ActiveRecord::RecordNotFound
      limits_concurrency key: ->(id) { Site.host_of(ArticleImage.find(id).url) }, group: "Site", duration: 2.minutes

      def perform(image_id)
        syncer = Syncer.new(ArticleImage.find(image_id))
        syncer.call
      rescue Site::Reservation::UnavailableError => e
        syncer.postpone(e.turn_at || e.available_at)
      end
    end
  end
end
