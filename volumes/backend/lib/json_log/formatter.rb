require "json"
require "logger"
require "time"
require "active_support"

module JsonLog
  class Formatter < ::Logger::Formatter
    CONTEXT_KEYS = %i[request_id job job_id].freeze
    MASK = "[FILTERED]".freeze
    # パスワードの中の「/」や「@」を取りこぼさないよう、「:」があれば、空白までの最後の「@」より前をすべて消す。
    URL_CREDENTIALS = %r{(?<=://)[^\s/]*(?::\S*)?@}
    URL_QUERY = %r{(://[^\s?#]*)[?#]\S*}

    def call(severity, time, _progname, message)
      fields = message.is_a?(Hash) ? message : { msg: message }
      context = ActiveSupport.event_reporter.context.slice(*CONTEXT_KEYS)
      line = { time: time.utc.iso8601(3), level: severity.downcase, **context, **fields }
      "#{JSON.generate(line.compact.transform_values { |value| clean(value) })}\n"
    end

    private

    def clean(value)
      case value
      when Numeric, true, false then value
      when Array then value.map { |item| clean(item) }
      else mask(value.to_s.dup.force_encoding(Encoding::UTF_8).scrub)
      end
    end

    def mask(text)
      text.gsub(URL_CREDENTIALS, "#{MASK}@").gsub(URL_QUERY, "\\1?#{MASK}")
    end
  end
end
