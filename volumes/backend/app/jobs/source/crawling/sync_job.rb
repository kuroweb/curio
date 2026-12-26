class Source
  module Crawling
    # 取得の失敗は情報源の次回時刻を延ばして再試行するので、ジョブとしては再試行しない。
    class SyncJob < ApplicationJob
      TIME_LIMIT = 60.seconds

      queue_as :fetch
      # 取得している間に情報源が消された。
      discard_on ActiveRecord::RecordNotFound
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
        wait_for_site(source, e)
      rescue StandardError
        syncer.fail_with("想定外のエラーで取得できませんでした")
        raise
      end

      # 長く待つジョブを残すと、待つ間に次の予定のジョブが重なるので、次回時刻をずらす。
      def wait_for_site(source, error)
        return Postponer.call(source, next_fetch_at: error.available_at, fetch_queued_at: nil) if error.turn_at.nil?

        Postponer.call(source, fetch_queued_at: error.turn_at)
        retry_job(wait_until: error.turn_at)
      end
    end
  end
end
