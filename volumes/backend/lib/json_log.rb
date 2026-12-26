require "active_support"
require "active_support/log_subscriber"
require_relative "json_log/formatter"
require_relative "json_log/request_logger"
require_relative "json_log/job_log_subscriber"
require_relative "json_log/puma_error_logger"

module JsonLog
  MAX_TRACE_LINES = 10

  def self.subscribe
    # 読み込んだときに既定の購読が始まるので、先に読み込んでから外す。
    require "action_controller/log_subscriber"
    require "active_job/log_subscriber"
    require "solid_queue/log_subscriber"
    require_relative "json_log/solid_queue_log_subscriber"

    ActionController::LogSubscriber.detach_from(:action_controller)
    ActiveJob::LogSubscriber.detach_from(:active_job)
    SolidQueue::LogSubscriber.detach_from(:solid_queue)
    RequestLogger::RescuedExceptionSubscriber.attach_to(:action_controller)
    JobLogSubscriber.attach_to(:active_job)
    SolidQueueLogSubscriber.attach_to(:solid_queue, inherit_all: true)
  end

  # PostgreSQL の例外は2行目から後に、保存しようとした行の値を載せる。
  def self.error_fields(exception)
    trace = Rails.backtrace_cleaner.clean(exception.backtrace || []).presence || exception.backtrace || []
    { error: exception.class.name, error_msg: exception.message.lines.first&.chomp,
      trace: trace.first(MAX_TRACE_LINES).join("\n") }
  end
end
