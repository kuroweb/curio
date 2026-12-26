module Llm
  class DailyLimit
    # 未設定、数でない値、0以下は nil にし、LLM を呼ばせない。
    def self.usd
      limit = BigDecimal(ENV["LLM_DAILY_LIMIT_USD"].to_s, exception: false)
      limit if limit&.finite? && limit.positive?
    end
  end
end
