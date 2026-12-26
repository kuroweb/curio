module Api
  module V1
    class StatusController < Api::ApplicationController
      def show
        render json: { database: "ok", worker_last_processed_at: WorkerHeartbeat.last_processed_at }
      rescue ActiveRecord::ConnectionNotEstablished, ActiveRecord::ConnectionFailed => e
        logger.error("DB に接続できません: #{e.class}")
        render json: { database: "unavailable", worker_last_processed_at: nil }, status: :service_unavailable
      end
    end
  end
end
