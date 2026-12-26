threads_count = ENV.fetch("RAILS_MAX_THREADS", 3)
threads threads_count, threads_count

port ENV.fetch("PORT", 3000)

if ENV["RAILS_ENV"] == "production"
  # この時点では Rails を読み込んでいないので、Rails を使わないものだけを読み込む。
  require_relative "../lib/json_log/formatter"
  require_relative "../lib/json_log/puma_error_logger"

  formatter = JsonLog::Formatter.new
  log_formatter { |message| formatter.call("INFO", Time.now.utc, nil, "Puma: #{message.sub(/\A[\s*-]+/, '')}").chomp }
  Puma::ErrorLogger.prepend(JsonLog::PumaErrorLogger)
end
