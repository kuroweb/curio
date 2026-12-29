RSpec.describe Llm::Client do
  let(:client) { described_class.new(system: "指示", content: "記事; $(id)", schema: { type: "object" }) }

  before { stub_llm_env }

  it "structured output と、トークン数、見積もりの金額を返すこと" do
    stub_llm(llm_result({ a: 1 }))

    expect(client.call).to have_attributes(output: { a: 1 }, input_tokens: 1000, output_tokens: 500, cost_usd: 0.007)
  end

  it "schema がなければ、JSON Schema を渡さず、テキストを返すこと" do
    client = described_class.new(system: "指示", content: "記事")
    stub_llm(llm_text("訳文"))

    expect(client.call.output).to eq("訳文")
    expect(claude_received("arguments")).not_to include("--json-schema")

    stub_llm(llm_text(nil))
    expect { client.call }.to raise_error(Llm::Error, "出力がありません")
  end

  it "tools と設定ファイルを無効にし、記事は標準入力で、空のフォルダから起動すること" do
    stub_llm(llm_result({}))

    client.call

    expect(claude_received("arguments").split("\0", -1)[0...-1]).to eq(
      ["-p", "--model", "claude-sonnet-5-6", "--tools", "", "--strict-mcp-config", "--setting-sources", "",
       "--disable-slash-commands", "--no-session-persistence", "--output-format", "json",
       "--system-prompt", "指示", "--json-schema", '{"type":"object"}']
    )
    expect(claude_received("input")).to eq("記事; $(id)")
    expect(claude_received("files")).to eq("")
  end

  it "必要な環境変数だけを渡し、API キー、送り先、DB の接続情報を渡さないこと" do
    names = %w[ANTHROPIC_API_KEY ANTHROPIC_AUTH_TOKEN ANTHROPIC_BASE_URL DB_PASSWORD DATABASE_URL SECRET_KEY_BASE
               DYNAMIC_PROXY_LIST_URL]
    stub_const("ENV", ENV.to_h.merge(names.index_with("secret")))
    stub_llm(llm_result({}))

    client.call

    # PWD、SHLVL、_ は、偽物を動かすシェルが足す。
    received = claude_received("environment").scan(/^(\w+)=/).flatten - %w[PWD OLDPWD SHLVL _]
    expect(received).to contain_exactly("PATH", "HOME", "TMPDIR", "CLAUDE_CODE_OAUTH_TOKEN", "DISABLE_UPDATES",
                                        "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC", "DISABLE_PROMPT_CACHING",
                                        "CLAUDE_CODE_MAX_RETRIES")
  end

  it "使った一時フォルダを残さないこと" do
    stub_llm(llm_result({}))

    client.call

    expect(Dir.exist?(claude_received("environment")[/^HOME=(.+)/, 1])).to be(false)
  end

  it "失敗を理由とともに伝え、理由に結果の文を入れないこと" do
    {
      llm_error(401, "authentication_error") => "Claude Code がエラーを返しました（401 authentication_error）",
      llm_error(429, "rate_limit_error") => "Claude Code がエラーを返しました（429 rate_limit_error）",
      llm_result({ a: 1 }, is_error: true) => "Claude Code がエラーを返しました（success）",
      llm_result(nil).except(:structured_output) => "structured output がありません"
    }.each do |result, message|
      stub_llm(result)

      expect { client.call }.to raise_error(Llm::Error, message)
    end
  end

  it "0以外で終わったときと、結果を読み取れないときは、失敗にすること" do
    stub_claude("echo '#{llm_result({ a: 1 }).to_json}'; exit 3")
    expect { client.call }.to raise_error(Llm::Error, "Claude Code が異常終了しました（終了コード 3）")

    stub_claude("echo 'secret detail'")
    expect { client.call }.to raise_error(Llm::Error, "structured output がありません")
  end

  it "Claude Code がなければ、失敗にすること" do
    stub_const("ENV", ENV.to_h.merge("PATH" => "/nonexistent"))

    expect { client.call }.to raise_error(Llm::Error, "Claude Code を起動できませんでした（ENOENT）")
  end

  it "時間内に終わらなければ、Claude Code が起動したプロセスも止めること" do
    stub_const("#{described_class}::TIMEOUT", 0.5)
    stub_claude("sleep 60 & echo $! > child; echo $$ > parent; wait")

    expect { client.call }.to raise_error(Llm::Error, "Claude Code が時間内に終わりませんでした")

    states = %w[parent child].map do |name|
      File.read("/proc/#{claude_received(name).strip}/stat").split[2]
    rescue Errno::ENOENT
      "gone"
    end
    # 親を失ったプロセスは、コンテナの最初のプロセスが回収するまで Z で残る。
    expect(states).to all(match(/\A(gone|Z)\z/))
  end
end
