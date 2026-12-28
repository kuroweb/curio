RSpec.describe "/api/v1/article/articles/:article_id の日本語訳と詳しい要点", type: :request do
  let(:article) { create_article }
  let(:content) { ArticleContent.create!(article:, body_html: "Hello, world. " * 40) }
  let(:headers) { { "Sec-Fetch-Site" => "same-origin" } }

  before { content }

  def path(resource = "translation", id: article.id)
    "/api/v1/article/articles/#{id}/#{resource}"
  end

  def request_aid(...)
    post path(...), headers:
  end

  def add_aid(kind: "translation", **attributes)
    article.reading_aids.create!(kind:, source_digest: ArticleReadingAid.digest_of(content.body_html), **attributes)
  end

  def error_message
    assert_schema_conform(400)
    response.parsed_body.dig("error", "message")
  end

  it "GET は、頼んでいなければ status を null にすること" do
    get path
    assert_schema_conform(200)
    expect(response.parsed_body).to eq("available" => true, "status" => nil, "error" => nil, "body" => nil)

    get path("detailed_digest")
    assert_schema_conform(200)
    expect(response.parsed_body).to eq("available" => true, "status" => nil, "error" => nil,
                                       "points" => [], "novelty" => nil, "terms" => [])
  end

  it "GET は、日本語訳の画像に、調べた大きさを足すこと" do
    article.images.create!(url: "https://example.com/a.png", width: 800, height: 600)
    add_aid(content: { body: '<figure><img src="https://example.com/a.png" alt=""></figure>' },
            finished_at: Time.current)

    get path

    expect(response.parsed_body["body"])
      .to eq('<figure><img src="https://example.com/a.png" alt="" width="800" height="600"></figure>')
  end

  it "GET は、書き終えたものを返すこと" do
    terms = [{ "term" => "語", "description" => "説明" }]
    add_aid(content: { body: "訳" }, finished_at: Time.current)
    add_aid(kind: "detailed_digest", content: { points: %w[a b c], novelty: "d", terms: }, finished_at: Time.current)

    get path
    assert_schema_conform(200)
    expect(response.parsed_body).to include("status" => "succeeded", "body" => "訳")

    get path("detailed_digest")
    assert_schema_conform(200)
    expect(response.parsed_body).to include("points" => %w[a b c], "novelty" => "d", "terms" => terms)
  end

  it "GET は、日本語の記事の日本語訳と、本文のない記事では available を false にすること" do
    content.update!(body_html: "日本語の本文です。" * 60)
    get path
    expect(response.parsed_body["available"]).to be(false)
    get path("detailed_digest")
    expect(response.parsed_body["available"]).to be(true)

    content.destroy!
    get path("detailed_digest")
    assert_schema_conform(200)
    expect(response.parsed_body["available"]).to be(false)
  end

  it "GET は、書いたあとに本文が変わっていれば、古いものを返さず、もう一度頼めること" do
    aid = add_aid(content: { body: "訳" }, finished_at: Time.current)
    content.update!(body_html: "Changed")

    get path
    expect(response.parsed_body).to include("status" => nil, "body" => nil)

    request_aid
    assert_schema_conform(202)
    expect(response.parsed_body["status"]).to eq("queued")
    expect(article.reading_aids.sole.id).not_to eq(aid.id)
  end

  it "POST は、順番待ちとして返してジョブを積み、続けて頼まれても増やさないこと" do
    2.times { request_aid }

    assert_schema_conform(202)
    expect(response.parsed_body).to include("status" => "queued", "error" => nil)
    expect(SolidQueue::Job.sole).to have_attributes(class_name: "Article::ReadingAid::RunJob", queue_name: "llm")
  end

  it "POST は、書き終えていれば、回数を使い切っていても、それを返すこと" do
    add_aid(content: { body: "訳" }, finished_at: Time.current)
    20.times { LlmCall.create!(purpose: "article_translation", model: "a", prompt_version: "a") }

    request_aid

    assert_schema_conform(202)
    expect(response.parsed_body).to include("status" => "succeeded", "body" => "訳")
    expect(SolidQueue::Job.count).to eq(0)
  end

  it "POST は、失敗したか、途中で止まったまま30分が過ぎていれば、もう一度始めること" do
    add_aid(error: "失敗", finished_at: Time.current)
    get path
    expect(response.parsed_body).to include("status" => "failed", "error" => "失敗")
    request_aid
    expect(response.parsed_body).to include("status" => "queued", "error" => nil)

    travel_to(31.minutes.from_now)
    get path
    expect(response.parsed_body).to include("status" => "failed", "error" => "途中で止まりました")
    request_aid
    expect(response.parsed_body["status"]).to eq("queued")
  end

  it "POST は、作れない記事と、1日の回数を使い切ったときに、理由とともに 400 を返すこと" do
    20.times { LlmCall.create!(purpose: "article_translation", model: "a", prompt_version: "a") }
    request_aid
    expect(error_message).to eq("1日20回までです。明日また試してください")

    content.update!(body_html: "短い")
    %w[translation detailed_digest].each do |resource|
      request_aid(resource)
      expect(error_message).to eq("この記事には作れません")
    end
    expect(ArticleReadingAid.count).to eq(0)
  end

  it "記事がなければ 404 を返すこと" do
    get path(id: 0)
    assert_schema_conform(404)

    request_aid("detailed_digest", id: 0)
    assert_schema_conform(404)
  end
end
