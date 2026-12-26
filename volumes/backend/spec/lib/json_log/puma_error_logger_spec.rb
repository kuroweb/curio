require "puma"
require "puma/log_writer"

RSpec.describe JsonLog::PumaErrorLogger do
  it "要求の query を出さずに、例外を1行の JSON にすること" do
    output = StringIO.new
    error_logger = Class.new(Puma::ErrorLogger) { prepend JsonLog::PumaErrorLogger }.new(output)
    request = Struct.new(:env).new({ "REQUEST_METHOD" => "GET", "QUERY_STRING" => "secret" })

    error_logger.info(text: "HTTP parse error", error: RuntimeError.new("不正"), req: request)

    expect(output.string.lines.size).to eq(1)
    expect(JSON.parse(output.string)).to include("level" => "error", "msg" => "Puma: HTTP parse error",
                                                 "error" => "RuntimeError", "error_msg" => "不正")
    expect(output.string).not_to include("secret")
  end

  it "Rails を読み込む前に、config/puma.rb から組み込めること" do
    script = 'config = Puma::Configuration.new(config_files: ["config/puma.rb"]); config.clamp; ' \
             'puts config.options[:log_formatter].call("* Listening")'
    output, status = Open3.capture2e({ "RAILS_ENV" => "production" },
                                     "bundle", "exec", "ruby", "-rpuma", "-rpuma/cli", "-e", script,
                                     chdir: Rails.root.to_s)

    expect(status).to be_success, output
    expect(JSON.parse(output)).to include("level" => "info", "msg" => "Puma: Listening")
  end
end
