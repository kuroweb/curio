RSpec.describe Source::FetchTarget do
  def query_of(target)
    Rack::Utils.parse_query(URI(target[:url]).query)
  end

  it "Hacker News の条件から、検索の URL を作ること" do
    target = described_class.call("hacker_news", search_query: "  ruby  C++ ", min_points: 50)

    expect(target).to include(search_query: "ruby C++", min_points: 50)
    expect(target[:url]).to start_with("https://hn.algolia.com/api/v1/search_by_date?")
    expect(query_of(target)).to include("query" => "ruby C++", "tags" => "story", "numericFilters" => "points>=50",
                                        "attributesToRetrieve" => "title,url,story_text,created_at_i,points")
  end

  it "検索語を、題名の代わりにリンク先の URL から探せること" do
    title = described_class.call("hacker_news", search_query: "example.com", min_points: 30)
    url = described_class.call("hacker_news", search_query: "example.com", search_attribute: "url", min_points: 30)

    expect(title[:search_attribute]).to eq("title")
    expect(query_of(title)).to include("restrictSearchableAttributes" => "title")
    expect(url[:search_attribute]).to eq("url")
    expect(query_of(url)).to include("restrictSearchableAttributes" => "url")
  end

  it "検索語がなければ、探す場所が違っても同じ URL にすること" do
    urls = %w[title url].map do |search_attribute|
      described_class.call("hacker_news", search_attribute:, min_points: 30)[:url]
    end

    expect(urls.uniq.size).to eq(1)
  end

  it "検索語がなければ、ポイントの下限だけで絞ること" do
    target = described_class.call("hacker_news", min_points: 300)

    expect(target[:search_query]).to be_nil
    expect(query_of(target)).to include("query" => "", "numericFilters" => "points>=300")
  end

  it "Web ページでは、一覧のページの URL と、前後の空白を除いたセレクターを返すこと" do
    expect(described_class.call("html", url: " https://example.com/news#top ", link_selector: " main a:has(h2, h3) "))
      .to eq(url: "https://example.com/news", link_selector: "main a:has(h2, h3)")
  end

  [
    [{ link_selector: nil }, /セレクターを入力/],
    [{ link_selector: " " }, /セレクターを入力/],
    [{ link_selector: "a" * 201 }, /200文字以内/],
    [{ link_selector: "main >" }, /書き方が正しくありません/],
    [{ link_selector: "a:unknown(1)" }, /書き方が正しくありません/],
    [{ link_selector: "a", url: nil }, /URL を入力/],
    [{ link_selector: "a", min_points: 1 }, /Hacker News でだけ/]
  ].each do |attributes, message|
    it "Web ページの #{attributes.inspect.truncate(60)} は受け付けないこと" do
      expect { described_class.call("html", url: "https://example.com", **attributes) }
        .to raise_error(ArgumentError, message)
    end
  end

  [
    [{}, /ポイントの下限/],
    [{ min_points: 0 }, /ポイントの下限/],
    [{ min_points: 10_001 }, /ポイントの下限/],
    [{ min_points: "10" }, /ポイントの下限/],
    [{ min_points: 10, search_query: " " }, /検索語を入力/],
    [{ min_points: 10, search_query: "a" * 201 }, /200文字以内/],
    [{ min_points: 10, search_attribute: "author" }, /検索語を探す場所/],
    [{ min_points: 10, url: "https://example.com" }, /URL を指定できません/],
    [{ min_points: 10, link_selector: "a" }, /Web ページでだけ/]
  ].each do |attributes, message|
    it "#{attributes.inspect.truncate(60)} は受け付けないこと" do
      expect { described_class.call("hacker_news", **attributes) }.to raise_error(ArgumentError, message)
    end
  end
end
