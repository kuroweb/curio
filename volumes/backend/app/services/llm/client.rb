module Llm
  # Claude Code を1回だけ起動し、schema があれば structured output、なければテキストを受け取る。サブスクリプションのトークンは、Claude Code からだけ使える。
  class Client
    MODEL = "claude-sonnet-5-6".freeze
    COMMAND = [
      "claude", "-p", "--model", MODEL, "--tools", "", "--strict-mcp-config", "--setting-sources", "",
      "--disable-slash-commands", "--no-session-persistence", "--output-format", "json"
    ].freeze
    ENVIRONMENT = {
      "DISABLE_UPDATES" => "1", "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC" => "1",
      "DISABLE_PROMPT_CACHING" => "1",
      # 既定の10回だと、エラーの理由が分かる前に TIMEOUT が過ぎる。
      "CLAUDE_CODE_MAX_RETRIES" => "2"
    }.freeze
    TIMEOUT = 300

    Response = Data.define(:output, :input_tokens, :output_tokens, :cost_usd)

    def self.configured?
      ENV["CLAUDE_CODE_OAUTH_TOKEN"].present?
    end

    def initialize(system:, content:, schema: nil)
      @system = system
      @content = content
      @schema = schema
    end

    def call
      Dir.mktmpdir do |directory|
        status = Timeout.timeout(TIMEOUT) { run(directory) }
        build_response(File.read(File.join(directory, "output")), status)
      end
    rescue Timeout::Error
      raise Error, "Claude Code が時間内に終わりませんでした"
    rescue SystemCallError => e
      raise Error, "Claude Code を起動できませんでした（#{e.class.name.demodulize}）"
    end

    private

    def run(directory)
      home, work = %w[home work].map { |name| File.join(directory, name).tap { |path| Dir.mkdir(path) } }
      input = File.join(directory, "input")
      File.write(input, @content)
      # 子プロセスが起動したプロセスも止められるよう、グループを分ける。
      pid = Process.spawn(environment(home), *COMMAND, "--system-prompt", @system, *schema_options,
                          in: input, out: File.join(directory, "output"), err: File::NULL,
                          chdir: work, unsetenv_others: true, pgroup: true)
      status = Process.wait2(pid).last
      pid = nil
      status
    ensure
      stop(pid) if pid
    end

    def schema_options
      @schema ? ["--json-schema", @schema.to_json] : []
    end

    # DB の接続情報などを渡さない。ANTHROPIC_API_KEY は、渡すとトークンより優先され、従量課金になる。
    def environment(home)
      ENVIRONMENT.merge("HOME" => home, "TMPDIR" => home, **ENV.to_h.slice("PATH", "CLAUDE_CODE_OAUTH_TOKEN"))
    end

    def stop(pid)
      Process.kill(:KILL, -pid)
      Process.wait(pid)
    end

    # API のエラーでも subtype は success になるので、is_error を見る。
    def build_response(text, status)
      result = parse(text)
      raise Error, "Claude Code がエラーを返しました（#{reason_of(result)}）" if result[:is_error]
      raise Error, "Claude Code が異常終了しました（終了コード #{status.exitstatus.inspect}）" unless status.success?

      Response.new(output: output_of(result), cost_usd: result[:total_cost_usd], **tokens_of(result[:usage].to_h))
    end

    def output_of(result)
      output, name = @schema ? [result[:structured_output], "structured output "] : [result[:result], "出力"]
      raise Error, "#{name}がありません" if output.nil?

      output
    end

    def parse(text)
      result = JSON.parse(text, symbolize_names: true)
      result.is_a?(Hash) ? result : {}
    rescue JSON::ParserError
      {}
    end

    # result の文は、記事の中身を含むことがあるので使わない。
    def reason_of(result)
      result.values_at(:api_error_status, :api_error_type, :api_error, :subtype).compact.first(2).join(" ")
    end

    # キャッシュに書いた分と読んだ分は、input_tokens に入らない。
    def tokens_of(usage)
      input = usage.values_at(:input_tokens, :cache_creation_input_tokens, :cache_read_input_tokens)
      { input_tokens: input.sum(&:to_i), output_tokens: usage[:output_tokens] }
    end
  end
end
