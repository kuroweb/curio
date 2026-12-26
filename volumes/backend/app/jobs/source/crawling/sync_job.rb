class Source
  module Crawling
    # 取得の失敗は情報源の次回時刻を延ばして再試行するので、ジョブとしては再試行しない。
    class SyncJob < ApplicationJob
      TIME_LIMIT = 60.seconds
      MAX_WAIT = 5.minutes

      queue_as :fetch
      limits_concurrency key: ->(id) { Site.host_of(Source.find(id).url) }, group: "Site", duration: 2.minutes

      def perform(source_id)
        source = Source.find_by(id: source_id)
        return unless source&.enabled?

        sync(source)
      end

      private

      def sync(source)
        syncer = Syncer.new(source)
        Timeout.timeout(TIME_LIMIT) { syncer.call }
      rescue Site::Reservation::UnavailableError => e
        wait_for_site(source, e.available_at)
      rescue StandardError
        syncer.fail_with("想定外のエラーで取得できませんでした")
        raise
      end

      # 長く待つジョブを残すと、待つ間に次の予定のジョブが重なるので、次回時刻をずらす。
      def wait_for_site(source, available_at)
        return retry_job(wait_until: available_at) if available_at <= MAX_WAIT.from_now

        Postponer.call(source, available_at)
      end
    end
  end
end
