module JsonLog
  class RequestLogger
    # rescue_from で処理した例外は、ミドルウェアまで届かない。
    class RescuedExceptionSubscriber < ActiveSupport::LogSubscriber
      def rescue_from_callback(event)
        Rails.event.set_context(exception: event.payload[:exception])
      end
    end

    def initialize(app)
      @app = app
    end

    def call(env)
      started_at = monotonic_time
      request = ActionDispatch::Request.new(env)
      Rails.event.set_context(request_id: request.request_id)
      # 例外の画面を作るときに、method と path が書き換えられる。
      method = request.request_method
      path = request.path
      response = @app.call(env)
      status = response.first
      log(status, msg: "#{method} #{path} #{status}", method:, path:, status:,
                  duration_ms: (monotonic_time - started_at).round(1), **error_fields(env, status))
      response
    end

    private

    def log(status, **fields)
      Rails.logger.public_send(status >= 500 ? :error : :info, fields)
    end

    # 要求の誤りで起きた例外の文言には、本文の一部が入ることがある。
    def error_fields(env, status)
      exception = Rails.event.context[:exception] || env["action_dispatch.exception"]
      return {} unless exception

      fields = JsonLog.error_fields(exception)
      status >= 500 ? fields : fields.except(:error_msg)
    end

    def monotonic_time
      Process.clock_gettime(Process::CLOCK_MONOTONIC, :float_millisecond)
    end
  end
end
