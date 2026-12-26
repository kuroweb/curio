module LlmHelper
  MESSAGES_URL = "https://api.anthropic.com/v1/messages".freeze

  # 手元の環境変数に影響されず、実際の API も呼ばない。
  def stub_llm_env(api_key: "test-key", limit: "1", fields: nil)
    values = { "ANTHROPIC_API_KEY" => api_key, "LLM_DAILY_LIMIT_USD" => limit, "EDITION_FIELDS" => fields }
    stub_const("ENV", ENV.to_h.merge(values).compact)
  end

  def llm_message(output, stop_reason: "end_turn", input_tokens: 1000, output_tokens: 500)
    text = output.is_a?(String) ? output : output.to_json
    { status: 200, headers: { "Content-Type" => "application/json" },
      body: { id: "msg_1", type: "message", role: "assistant", model: "claude-sonnet-5-6",
              content: [{ type: "thinking", thinking: "", signature: "s" }, { type: "text", text: }],
              stop_reason:, stop_sequence: nil, usage: { input_tokens:, output_tokens: } }.to_json }
  end

  def llm_error(status)
    { status:, headers: { "Content-Type" => "application/json" },
      body: { type: "error", error: { type: "api_error", message: "secret detail" } }.to_json }
  end

  def edition_topic(*article_ids, **attributes)
    { headline: "見出し", summary: "要約", reason: "理由", article_ids: }.merge(attributes)
  end

  def edition_output(front: nil, main: [], briefs: [], dropped: [])
    { front:, main:, briefs:, dropped: }
  end
end

RSpec.configure { |config| config.include LlmHelper }
