RSpec.describe Article::Search::SavedList do
  before { freeze_time }

  it "公開日によらず、取っておいた日時の新しい順に返すこと" do
    old = create_article(published_at: 1.hour.ago, saved_at: 2.days.ago)
    new = create_article(published_at: 1.year.ago, saved_at: 1.day.ago)

    expect(described_class.call.articles).to eq([new, old])
  end

  it "同じ日時の記事があっても、途中で外しても、続きを抜けも重なりもなく返すこと" do
    articles = Array.new(described_class::PAGE_SIZE + 2) { create_article(saved_at: 1.day.ago) }
    first = described_class.call
    first.articles.each { |article| article.update!(saved_at: nil) }

    second = described_class.call(cursor: first.next_cursor)

    expect((first.articles + second.articles).map(&:id)).to eq(articles.map(&:id).reverse)
    expect(second.next_cursor).to be_nil
  end

  it "ちょうど1ページで終わるとき、続きがないとすること" do
    described_class::PAGE_SIZE.times { create_article(saved_at: Time.current) }

    expect(described_class.call.next_cursor).to be_nil
  end
end
