RSpec.describe "/api/v1/source/opml_imports", type: :request do
  let(:headers) { { "Origin" => "http://www.example.com" } }
  let(:path) { "/api/v1/source/opml_imports" }

  it "POST は、フィードを登録し、登録した件数と、飛ばしたフィードを返すこと" do
    create_source(url: "https://example.com/a")
    opml = <<~XML
      <opml version="2.0"><body><outline text="技術">
        <outline type="rss" text="A" xmlUrl="https://example.com/a"/>
        <outline type="rss" text="B" xmlUrl="https://example.com/b"/>
      </outline></body></opml>
    XML

    post path, params: { opml: }, headers:, as: :json

    assert_schema_conform(200)
    expect(response.parsed_body).to eq(
      "imported_count" => 1,
      "skipped" => [{ "name" => "A", "url" => "https://example.com/a", "reason" => "すでに登録されています" }]
    )
    expect(Source.pluck(:url)).to contain_exactly("https://example.com/a", "https://example.com/b")
  end

  it "POST は、OPML として読めなければ、理由を付けて 400 を返すこと" do
    [{ opml: "<opml>" }, { opml: { a: 1 } }, {}].each do |params|
      post path, params:, headers:, as: :json

      assert_response_schema_confirm(400)
    end
    expect(response.parsed_body.dig("error", "message")).to eq("OPML ファイルの中身がありません")
    expect(Source.count).to eq(0)
  end
end
