RSpec.describe Article::SocialCount::SyncJob do
  let(:now) { Time.utc(2026, 6, 1) }
  let(:zenn_url) { "https://zenn.dev/api/articles/abc" }
  let(:qiita_url) { "https://qiita.com/api/v2/items/0123456789abcdef0123" }
  let(:zenn) { create_count("zenn_like", "https://zenn.dev/user/articles/abc?locale=en") }
  let(:qiita) { create_count("qiita_like", "https://qiita.com/user/items/0123456789abcdef0123") }

  before do
    stub_resolver
    stub_proxies
    travel_to(now)
  end

  def create_count(kind, normalized_url)
    create_article(create_source(url: "https://example.com/#{kind}"), normalized_url:)
      .social_counts.create!(kind:, count: 3, counted_at: now - 1.day, next_fetch_at: now + 1.day)
  end

  def sync(social_count)
    open_sites
    described_class.perform_now(social_count.id)
    social_count.reload
  end

  it "Zenn と Qiita の API から、いいねの数を取ること" do
    stub_request(:get, zenn_url).with(headers: { "Accept" => "application/json" })
                                .to_return(body: { article: { liked_count: 12 } }.to_json)
    stub_request(:get, qiita_url).to_return(body: { likes_count: 0 }.to_json)

    expect(sync(zenn)).to have_attributes(count: 12, counted_at: now, next_fetch_at: now + 1.day, last_error: nil)
    expect(sync(qiita)).to have_attributes(count: 0, counted_at: now)
  end

  [{ status: 403 }, { status: 404 }, { status: 429 }, { status: 500 },
   *["<html></html>", "[]", "null", "{}", '{"article":{"liked_count":null}}', '{"article":{"liked_count":-1}}']
     .map { |body| { body: } }].each do |response|
    it "#{response} では、前の数を残し、次の予定で取り直すこと" do
      stub_request(:get, zenn_url).to_return(response)

      expect(sync(zenn)).to have_attributes(count: 3, counted_at: now - 1.day, next_fetch_at: now + 1.day,
                                            last_error: be_present)
    end
  end

  it "Qiita の API の残りの回数が少なくなったら、回数が戻るまで、Qiita の数だけを待たせること" do
    waiting = create_article(create_source).social_counts.create!(kind: "qiita_like", next_fetch_at: now)
    zenn.update!(next_fetch_at: now)
    headers = { "Rate-Limit" => "60", "Rate-Remaining" => "5", "Rate-Reset" => (now + 20.minutes).to_i.to_s }
    request = stub_request(:get, qiita_url).to_return(body: { likes_count: 1 }.to_json, headers:)

    sync(qiita)
    expect(waiting.reload.next_fetch_at).to eq(now)

    request.to_return(body: { likes_count: 2 }.to_json, headers: headers.merge("Rate-Remaining" => "4"))
    expect(sync(qiita)).to have_attributes(count: 2, next_fetch_at: now + 1.day)
    expect(waiting.reload.next_fetch_at).to eq(now + 20.minutes)
    expect(zenn.reload.next_fetch_at).to eq(now)
    expect(Site.find_by!(host: "qiita.com").next_available_at).to eq(now + 10.seconds)
  end

  it "記事のページや情報源の取得と間隔を共有し、続けて接続できない間は待つこと" do
    Site.create!(host: "zenn.dev", next_available_at: now + 10.seconds)
    request = stub_request(:get, zenn_url)

    described_class.perform_now(zenn.id)

    expect(request).not_to have_been_requested
    expect(zenn.reload).to have_attributes(count: 3, next_fetch_at: now + 10.seconds, last_error: nil)
    keys = [described_class.new(zenn.id), described_class.new(qiita.id)].map(&:concurrency_key)
    expect(keys).to eq(%w[Site/zenn.dev Site/qiita.com])
  end

  it "プロキシを使えないときは、10分後に取り直すこと" do
    allow(Source::Crawling::Client).to receive(:call).and_raise(Source::Crawling::ProxyError, "プロキシ")

    expect(sync(zenn)).to have_attributes(count: 3, next_fetch_at: now + 10.minutes, last_error: "プロキシ")
  end

  it "記事が消えていたら、何もせずに終えること" do
    expect { described_class.perform_now(0) }.not_to raise_error
  end
end
