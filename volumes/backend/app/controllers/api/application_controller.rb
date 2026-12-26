module Api
  class ApplicationController < ActionController::API
    rescue_from StandardError, with: :internal_server_error
    rescue_from ActiveRecord::RecordNotUnique, with: :conflict
    rescue_from ActiveRecord::RecordNotFound, with: :not_found
    rescue_from ArgumentError, with: :bad_request

    private

    def bad_request(exception)
      render json: build_error_json(400, exception.message, []), status: :bad_request
    end

    def not_found
      render json: build_error_json(404, "見つかりません", []), status: :not_found
    end

    def conflict
      render json: build_error_json(409, "すでに登録されています", []), status: :conflict
    end

    def internal_server_error(exception)
      # 本番では JsonLog::RequestLogger が、要求のログに例外を入れる。
      logger.error("Internal Server Error. exception: #{exception.full_message}") unless Rails.env.production?
      render json: build_error_json(503, "サーバーでエラーが起きました", []), status: :service_unavailable
    end

    def build_error_json(code, message, details)
      { error: { code:, message:, details: } }
    end
  end
end
