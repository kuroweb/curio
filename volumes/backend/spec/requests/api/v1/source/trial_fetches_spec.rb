RSpec.describe "/api/v1/source/trial_fetches", type: :request do
  let(:headers) { { "Origin" => "http://www.example.com" } }

  it "POST は試し取得を登録し、GET /:id で結果を読めること" do
    post "/api/v1/source/trial_fetches", params: { url: "https://example.com/feed" }, headers:, as: :json

    assert_schema_conform(202)
    expect(SolidQueue::Job.sole.class_name).to eq("TrialFetch::RunJob")

    TrialFetch.sole.update!(finished_at: Time.current, item_count: 1, titles: ["記事"])
    get "/api/v1/source/trial_fetches/#{response.parsed_body['id']}"

    assert_schema_conform(200)
    expect(response.parsed_body).to include("item_count" => 1, "titles" => ["記事"], "error" => nil)
  end

  it "POST は Hacker News の条件から、取得する URL を作ること" do
    post "/api/v1/source/trial_fetches", params: { fetch_method: "hacker_news", min_points: 100 }, headers:, as: :json

    assert_schema_conform(202)
    expect(TrialFetch.sole).to have_attributes(fetch_method: "hacker_news",
                                               url: Source::FetchTarget.call("hacker_news", min_points: 100)[:url])
  end

  it "POST は Web ページの URL とセレクターを残すこと" do
    html = { fetch_method: "html", url: "https://example.com/news", link_selector: "main li a" }

    post "/api/v1/source/trial_fetches", params: html, headers:, as: :json

    assert_schema_conform(202)
    expect(TrialFetch.sole).to have_attributes(html)
  end

  it "POST は不正な URL に 400 を返すこと" do
    post "/api/v1/source/trial_fetches", params: { url: "javascript:alert(1)" }, headers:, as: :json

    assert_response_schema_confirm(400)
  end

  it "GET /:id は、なければ 404 を返すこと" do
    get "/api/v1/source/trial_fetches/0"

    assert_schema_conform(404)
  end
end
