module LlmHelper
  # 手元の環境変数に影響されず、本物の Claude Code も起動しない。
  def stub_llm_env(token: "test-token", fields: nil)
    values = { "CLAUDE_CODE_OAUTH_TOKEN" => token, "EDITION_FIELDS" => fields,
               "PATH" => "#{fake_claude_directory}:#{ENV.fetch('PATH')}" }
    stub_const("ENV", ENV.to_h.merge(values).compact)
  end

  def fake_claude_directory
    @fake_claude_directory ||= Dir.mktmpdir
  end

  # 渡された引数、環境変数、標準入力、作業フォルダの中身を残してから、script を実行する偽物を置く。
  def stub_claude(script)
    path = File.join(fake_claude_directory, "claude")
    File.write(path, <<~SHELL)
      #!/bin/sh
      cd_from=$(ls -A)
      cd #{fake_claude_directory}
      printf '%s' "$cd_from" > files
      printf '%s\\0' "$@" > arguments
      env > environment
      cat > input
      echo >> calls
      #{script}
    SHELL
    File.chmod(0o755, path)
  end

  # 呼ばれるたびに、次の結果を返す。最後の結果は繰り返す。
  def stub_llm(*results)
    results.each.with_index(1) do |result, n|
      File.write(File.join(fake_claude_directory, "result#{n}"), result.to_json)
    end
    stub_claude(<<~SHELL)
      n=$(wc -l < calls)
      [ "$n" -le #{results.size} ] || n=#{results.size}
      cat "result$((n))"
      ! grep -q '"is_error":true' "result$((n))"
    SHELL
  end

  def claude_received(name)
    File.read(File.join(fake_claude_directory, name))
  end

  def claude_call_count
    path = File.join(fake_claude_directory, "calls")
    File.exist?(path) ? File.readlines(path).size : 0
  end

  def llm_result(output, **attributes)
    { type: "result", subtype: "success", is_error: false, api_error_status: nil, result: "secret detail",
      structured_output: output, total_cost_usd: 0.007,
      usage: { input_tokens: 100, cache_creation_input_tokens: 600, cache_read_input_tokens: 300, output_tokens: 500 } }
      .merge(attributes)
  end

  def llm_text(text)
    llm_result(nil, result: text).except(:structured_output)
  end

  def llm_error(status, type)
    llm_result(nil, is_error: true, api_error_status: status, api_error_type: type).except(:structured_output)
  end

  def edition_topic(*article_ids, **attributes)
    { headline: "見出し", summary: "要約", reason: "理由", article_ids: }.merge(attributes)
  end

  def edition_output(front: nil, main: [], briefs: [], dropped: [])
    { front:, main:, briefs:, dropped: }
  end

  def deep_dive_paragraph(*article_ids, **attributes)
    { text: "段落", article_ids: }.merge(attributes)
  end

  def detailed_digest_output(points: %w[要点1 要点2 要点3], novelty: nil, terms: [])
    { points:, novelty:, terms: }
  end

  def deep_dive_output(what_happened: [], what_changes: [], who_is_affected: [], differences: [])
    { what_happened:, what_changes:, who_is_affected:, differences: }
  end
end

RSpec.configure do |config|
  config.include LlmHelper
  config.after { FileUtils.rm_rf(@fake_claude_directory) if @fake_claude_directory }
end
