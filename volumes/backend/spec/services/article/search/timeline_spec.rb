RSpec.describe Article::Search::Timeline do
  let(:source) { create_source }

  before { freeze_time }

  def titles(**)
    described_class.call(**).articles.map(&:title)
  end

  it "公開日の新しい順に返し、公開日がないか未来の記事は、初めて見た日時で並べること" do
    create_article(title: "2日前", published_at: 2.days.ago)
    create_article(title: "未来", published_at: 1.year.from_now, first_seen_at: 3.days.ago)
    create_article(title: "不明", published_at: nil, first_seen_at: 1.day.ago)
    create_article(title: "今日", published_at: 1.hour.ago)

    expect(titles).to eq(%w[今日 不明 2日前 未来])
  end

  it "情報源と未読で絞り込むこと" do
    create_article(source, title: "未読")
    create_article(source, title: "既読", read_at: Time.current)
    create_article(create_source(url: "https://example.org"), title: "別")

    expect(titles(source_id: source.id.to_s)).to contain_exactly("未読", "既読")
    expect(titles(source_id: source.id.to_s, unread: true)).to eq(["未読"])
  end

  it "同じ日時の記事があっても、途中で既読になっても、続きを抜けも重なりもなく返すこと" do
    articles = Array.new(described_class::PAGE_SIZE + 2) { create_article(published_at: 1.day.ago) }
    first = described_class.call(unread: true)
    first.articles.each { |article| article.update!(read_at: Time.current) }

    second = described_class.call(unread: true, cursor: first.next_cursor)

    expect((first.articles + second.articles).map(&:id)).to eq(articles.map(&:id).reverse)
    expect(second.next_cursor).to be_nil
  end

  it "ちょうど1ページで終わるとき、続きがないとすること" do
    described_class::PAGE_SIZE.times { create_article }

    expect(described_class.call.next_cursor).to be_nil
  end
end
