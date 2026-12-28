RSpec.describe Article::BodyImage::SyncJob do
  let(:now) { Time.utc(2026, 6, 1) }
  let(:url) { "https://example.com/a.png" }
  let(:image) { create_article(create_source).images.create!(url:, attempt_count: 1, next_fetch_at: now + 1.hour) }

  before do
    stub_resolver
    stub_proxies
    travel_to(now)
  end

  def sync(...)
    request = stub_request(:get, url).to_return(...)
    described_class.perform_now(image.id)
    image.reload
    request
  end

  it "画像の先頭だけを求め、大きさを記録すること" do
    request = sync(status: 206, body: png(width: 400, height: 225).first(100))

    headers = { "Range" => "bytes=0-65535", "Accept-Encoding" => "identity" }
    expect(request.with(headers:)).to have_been_requested.once
    expect(image).to have_attributes(width: 400, height: 225, next_fetch_at: nil, last_error: nil)
  end

  it "大きさを読み取れない応答と、相手サイトが断った画像は、取り直さないこと" do
    [{ body: "<html></html>" }, { body: '<svg xmlns="http://www.w3.org/2000/svg" width="10" height="10"/>' },
     { body: "" }, { status: 403 }].each do |response|
      open_sites
      image.update!(next_fetch_at: now + 1.hour, last_error: nil)
      sync(response)

      expect(image).to have_attributes(width: nil, height: nil, next_fetch_at: nil, last_error: be_present)
    end
  end

  it "一時的に取れなければ、次の予定を残すこと" do
    sync(status: 500)

    expect(image).to have_attributes(attempt_count: 1, next_fetch_at: now + 1.hour, last_error: /HTTP 500/)
  end

  it "相手サイトに続けて接続できない間と、プロキシを使えないときは、回数に数えずに待つこと" do
    Site.create!(host: "example.com", next_available_at: now + 10.seconds)
    request = sync(body: png)
    expect(request).not_to have_been_requested
    expect(image).to have_attributes(attempt_count: 0, next_fetch_at: now + 10.seconds)

    open_sites
    image.update!(attempt_count: 1)
    allow(Source::Crawling::Client).to receive(:call).and_raise(Source::Crawling::ProxyError, "プロキシ")
    described_class.perform_now(image.id)
    expect(image.reload).to have_attributes(attempt_count: 0, next_fetch_at: now + 10.minutes, last_error: "プロキシ")
  end

  it "画像が消えていたら、何もせずに終えること" do
    expect { described_class.perform_now(0) }.not_to raise_error
  end
end
