require_relative "../../lib/json_log"

Rails.application.configure do
  config.enable_reloading = false
  config.eager_load = true
  config.consider_all_requests_local = false
  # debug にすると、要求の本文と SQL の値がログに出る。
  config.log_level = "info"
  config.logger = ActiveSupport::Logger.new($stdout, formatter: JsonLog::Formatter.new)
  config.middleware.swap Rails::Rack::Logger, JsonLog::RequestLogger
  # 例外は要求のログに入れるので、複数行の既定のログを出さない。
  config.action_dispatch.debug_exception_log_level = :debug
  config.after_initialize { JsonLog.subscribe }
  config.active_support.report_deprecations = false
  config.active_record.dump_schema_after_migration = false
  config.active_record.attributes_for_inspect = [:id]
end
