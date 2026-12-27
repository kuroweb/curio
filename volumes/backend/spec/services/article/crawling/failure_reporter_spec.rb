RSpec.describe Article::Crawling::FailureReporter, :json_log do
  let(:source) { create_source(name: "技術ブログ") }

  def create_previews(count, source: self.source, **attributes)
    count.times { ArticlePreview.create!(article: create_article(source), last_error: "HTTP 403", **attributes) }
  end

  def report
    capture_json_log { described_class.call(source) }
  end

  it "最後に試した10件が続けて失敗していたら、情報源の名前と最後の理由を warn で1行だけ出すこと" do
    create_previews(1, last_error: nil)
    create_previews(9)
    create_previews(1, last_error: "HTTP 404")

    expect(report).to contain_exactly(
      include(level: "warn", msg: "情報源「技術ブログ」（source_id: #{source.id}）で、記事のページかサムネイルを、10件続けて取れませんでした: HTTP 404")
    )
  end

  it "試した記事が10件に満たないか、途中で1件でも取れていれば、何も出さないこと" do
    create_previews(9)
    expect(report).to be_empty

    create_previews(1, last_error: nil)
    create_previews(9)
    expect(report).to be_empty
  end

  it "まだ試していない記事と、ほかの情報源の記事は数えないこと" do
    create_previews(9)
    create_previews(1, source: create_source(url: "https://example.org/feed.xml"))
    create_previews(1, last_error: nil, next_fetch_at: 1.minute.from_now)
    expect(report).to be_empty

    create_previews(1)
    expect(report.size).to eq(1)
  end
end
