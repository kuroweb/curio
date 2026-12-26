module Api
  class ApplicationController < ActionController::API
    rescue_from StandardError, with: :internal_server_error

    private

    def internal_server_error(exception)
      logger.error("Internal Server Error. exception: #{exception.full_message}")
      render json: build_error_json(503, "Internal Server Error.", []), status: :service_unavailable
    end

    def build_error_json(code, message, details)
      { error: { code:, message:, details: } }
    end
  end
end
