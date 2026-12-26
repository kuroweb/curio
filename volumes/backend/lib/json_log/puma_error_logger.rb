module JsonLog
  # Puma の既定の文言には要求の query が入り、書式を変える設定もない。
  module PumaErrorLogger
    def info(options = {})
      error = options[:error]
      fields = { msg: "Puma: #{options[:text]}", **(error ? JsonLog.error_fields(error) : {}) }
      internal_write(Formatter.new.call("ERROR", Time.now.utc, nil, fields).chomp)
    end
  end
end
