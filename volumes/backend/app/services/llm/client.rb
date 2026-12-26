module Llm
  class Client
    MODEL = "claude-sonnet-5-6".freeze
    # SDK は環境変数でも送り先を変えられるので、ここで固定する。
    BASE_URL = "https://api.anthropic.com".freeze
    INPUT_USD_PER_TOKEN = BigDecimal("0.000002")
    OUTPUT_USD_PER_TOKEN = BigDecimal("0.00001")
    # 考える分も含む。
    MAX_OUTPUT_TOKENS = 16_000
    # API が出力の形の説明として足す分。
    EXTRA_INPUT_TOKENS = 2_000
    TIMEOUT = 240
    OVERLOADED = 529

    Response = Data.define(:text, :stop_reason, :input_tokens, :output_tokens) do
      def cost_usd
        (input_tokens * INPUT_USD_PER_TOKEN) + (output_tokens * OUTPUT_USD_PER_TOKEN)
      end
    end

    class << self
      def call(...)
        new(...).call
      end

      def configured?
        ENV["ANTHROPIC_API_KEY"].present?
      end
    end

    def initialize(system:, content:, schema:)
      @system = system
      @content = content
      @schema = schema
    end

    # 1トークンは1バイトより短くならないので、バイト数で数えれば実際の費用を下回らない。
    def max_cost_usd
      input = [@system, @content, @schema.to_json].sum(&:bytesize) + EXTRA_INPUT_TOKENS
      (input * INPUT_USD_PER_TOKEN) + (MAX_OUTPUT_TOKENS * OUTPUT_USD_PER_TOKEN)
    end

    def call
      # 読み込むとメモリを約75MB使うので、呼ぶプロセスでだけ読み込む。
      require "anthropic"
      build_response(client.messages.create(**params))
    rescue Anthropic::Errors::APIStatusError => e
      raise Error.new("API がエラーを返しました（HTTP #{e.status}）", billed: e.status >= 500 && e.status != OVERLOADED)
    rescue Anthropic::Errors::Error => e
      raise Error.new("API の応答を受け取れませんでした（#{e.class.name.demodulize}）", billed: true)
    end

    private

    # SDK に再試行させると、費用を確保しないまま呼び直してしまう。
    def client
      Anthropic::Client.new(api_key: ENV.fetch("ANTHROPIC_API_KEY"), base_url: BASE_URL, max_retries: 0,
                            timeout: TIMEOUT, middleware: method(:refuse_other_hosts))
    end

    # SDK はリダイレクトをたどり、別のホストにも本文を送る。
    def refuse_other_hosts(request, nxt)
      url = request.url
      raise Anthropic::Errors::Error, "送り先が違います" unless "#{url.scheme}://#{url.host}" == BASE_URL

      nxt.call(request)
    end

    def params
      { model: MODEL, max_tokens: MAX_OUTPUT_TOKENS, system_: @system,
        messages: [{ role: "user", content: @content }],
        output_config: { effort: "medium", format: { type: "json_schema", schema: @schema } } }
    end

    def build_response(message)
      text = message.content.rfind { |block| block.type == :text }&.text
      Response.new(text:, stop_reason: message.stop_reason.to_s, input_tokens: message.usage.input_tokens,
                   output_tokens: message.usage.output_tokens)
    end
  end
end
