RSpec.describe Source::Crawling::HackerNewsParser do
  def parse(body)
    url = "https://hn.algolia.com/api/v1/search_by_date"
    described_class.call(Source::Crawling::Crawler::Document.new(url:, headers: {}, body: body.b))
  end

  it "リンクの投稿は、リンク先を記事の URL にし、添えた文を本文にしないこと" do
    hit = hacker_news_hit(1, title: "AT&T の <T>", url: "https://example.com/1?utm_source=a", story_text: "紹介")

    expect(parse(hacker_news(hit)).sole).to have_attributes(
      identifier: "guid:1", title: "AT&T の <T>", url: "https://example.com/1?utm_source=a",
      normalized_url: "https://example.com/1", body: nil, image_url: nil,
      published_at: Time.utc(2026, 5, 31, 23, 59, 59)
    )
  end

  it "X のポストへのリンクは、元の URL を残し、ほかの情報源と束ねられる形に揃えること" do
    url = "https://twitter.com/example/status/20?s=20"

    expect(parse(hacker_news(hacker_news_hit(1, url:))).sole)
      .to have_attributes(url:, normalized_url: "https://x.com/i/status/20")
  end

  it "URL のない投稿は、投稿のページを記事の URL にし、文を本文にすること" do
    hit = hacker_news_hit(1, story_text: "I&#x27;m here.<p>Hello").except(:url)

    expect(parse(hacker_news(hit)).sole).to have_attributes(url: "https://news.ycombinator.com/item?id=1",
                                                            body: "I'm here. Hello",
                                                            body_html: "<p>I'm here.</p><p>Hello</p>")
  end

  it "http と https 以外のリンクは、投稿のページに置き換えること" do
    expect(parse(hacker_news(hacker_news_hit(1, url: "javascript:alert(1)"))).sole.url)
      .to eq("https://news.ycombinator.com/item?id=1")
  end

  it "ポイントを読み取り、数でなければ、ないものとすること" do
    hits = [300, nil, "x"].map.with_index(1) { |points, number| hacker_news_hit(number, points:) }

    expect(parse(hacker_news(*hits)).map(&:social_counts)).to eq([{ "hacker_news_point" => 300 }, {}, {}])
  end

  it "題名のない投稿は除き、0件も読み取れること" do
    expect(parse(hacker_news(hacker_news_hit(1, title: nil)))).to eq([])
    expect(parse(hacker_news)).to eq([])
  end

  ["<html></html>", "[]", "{}", '{"hits":null}', '{"hits":[1]}', '{"hits":[{"title":"a"}]}',
   '{"hits":[{"objectID":"1","title":"a"}]}'].each do |body|
    it "#{body} は、検索結果でないとして失敗すること" do
      expect { parse(body) }.to raise_error(Source::Crawling::Error, /Hacker News の検索結果/)
    end
  end
end
