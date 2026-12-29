module Api
  module V1
    class StatusController < Api::ApplicationController
      def show
        render json: { database: "ok", worker_last_processed_at: WorkerHeartbeat.last_processed_at,
                       latest_edition: Edition.newest_first.first.as_json(only: %w[issued_on status]),
                       llm_usage: LlmCall::Aggregation::DailyUsage.call }
      rescue ActiveRecord::ConnectionNotEstablished, ActiveRecord::ConnectionFailed => e
        logger.error("DB に接続できません: #{e.class}")
        render json: { database: "unavailable", worker_last_processed_at: nil, latest_edition: nil, llm_usage: nil },
               status: :service_unavailable
      end
    end
  end
end
