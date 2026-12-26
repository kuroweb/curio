class Source
  module Crawling
    class Enqueuer
      def self.call(...)
        new(...).call
      end

      # 同時に動いた別の振り分けや画面の操作が先に登録していたら二重には登録せず、情報源が消されていたら何もしない。
      def self.call_if_due(source)
        source.with_lock { new(source).call if source.due? }
      rescue ActiveRecord::RecordNotFound
        nil
      end

      def initialize(source)
        @source = source
      end

      def call
        @source.with_lock do
          raise ArgumentError, "休止中の情報源は取得できません" unless @source.enabled?
          next if @source.fetch_queued?

          @source.update!(next_fetch_at: Time.current + Interval.call(@source), fetch_queued_at: Time.current)
          SyncJob.perform_later(@source.id)
        end
        @source
      end
    end
  end
end
