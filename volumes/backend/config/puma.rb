threads_count = ENV.fetch("RAILS_MAX_THREADS", 3)
threads threads_count, threads_count

port ENV.fetch("PORT", 3000)

if ENV["RAILS_ENV"] == "production"
  require_relative "../lib/json_log"

  formatter = JsonLog::Formatter.new
  log_formatter { |message| formatter.call("INFO", Time.now.utc, nil, "Puma: #{message.sub(/\A[\s*-]+/, '')}").chomp }
  Puma::ErrorLogger.prepend(JsonLog::PumaErrorLogger)
end
