RSpec.describe Llm::Client do
  let(:client) { described_class.new(system: "指示", content: "記事", schema: { type: "object" }) }

  before { stub_llm_env }

  def error_of
    client.call
    nil
  rescue Llm::Error => e
    e
  end

  it "決めたモデルと出力の形で、ツールを渡さずに呼ぶこと" do
    request = stub_request(:post, LlmHelper::MESSAGES_URL).to_return(llm_message("{}"))

    response = client.call

    expect(response).to have_attributes(text: "{}", stop_reason: "end_turn", cost_usd: BigDecimal("0.007"))
    expected = { model: "claude-sonnet-5-6", max_tokens: 16_000, system: "指示",
                 messages: [{ role: "user", content: "記事" }],
                 output_config: { effort: "medium", format: { type: "json_schema", schema: { type: "object" } } } }
    expect(request.with { |sent| JSON.parse(sent.body, symbolize_names: true) == expected }).to have_been_requested.once
  end

  it "環境変数で送り先が変えられていても、決めた送り先を呼ぶこと" do
    stub_const("ENV", ENV.to_h.merge("ANTHROPIC_BASE_URL" => "https://example.com"))
    request = stub_request(:post, LlmHelper::MESSAGES_URL).to_return(llm_message("{}"))

    client.call

    expect(request).to have_been_requested.once
  end

  it "別のホストへのリダイレクトをたどらないこと" do
    other = stub_request(:any, "https://example.com/").to_return(llm_message("{}"))
    stub_request(:post, LlmHelper::MESSAGES_URL)
      .to_return(status: 307, headers: { "Location" => "https://example.com/" })

    expect(error_of).to be_billed
    expect(other).not_to have_been_requested
  end

  it "エラーの応答では再試行せず、理由に応答の中身を入れないこと" do
    { 401 => false, 429 => false, 529 => false, 500 => true }.each do |status, billed|
      WebMock.reset!
      request = stub_request(:post, LlmHelper::MESSAGES_URL).to_return(llm_error(status))

      expect(error_of).to have_attributes(message: "API がエラーを返しました（HTTP #{status}）", billed?: billed)
      expect(request).to have_been_requested.once
    end
  end

  it "応答が返らなければ、費用がかかったかもしれないとみなすこと" do
    stub_request(:post, LlmHelper::MESSAGES_URL).to_timeout

    expect(error_of).to have_attributes(message: /受け取れませんでした/, billed?: true)
  end

  it "費用の最大の見積もりに、入力のバイト数と、出力の上限を数えること" do
    bytes = "指示".bytesize + "記事".bytesize + { type: "object" }.to_json.bytesize + 2_000

    expect(client.max_cost_usd).to eq((bytes * BigDecimal("0.000002")) + BigDecimal("0.16"))
  end
end
