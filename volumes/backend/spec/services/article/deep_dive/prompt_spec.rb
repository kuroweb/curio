RSpec.describe Article::DeepDive::Prompt do
  let(:source) { create_source(name: "Ruby") }

  def add_article(body, **)
    create_article(source, **).tap { |article| ArticleContent.create!(article:, body:) }
  end

  def passed(articles)
    content = described_class.new(articles.map(&:reload)).to_h.fetch(:content)
    JSON.parse(content.delete_prefix("話題の記事:\n"), symbolize_names: true)
  end

  it "題名、情報源、日本時間の日時、本文を渡すこと" do
    article = add_article("本文", title: "題名", published_at: Time.utc(2026, 1, 1, 15))

    expect(passed([article])).to eq([{ id: article.id, title: "題名", sources: ["Ruby"], body: "本文",
                                       published_at: "2026-01-02 00:00", truncated: false }])
  end

  it "記事のページの本文のほうが長ければ、そちらを渡すこと" do
    article = add_article(nil)
    article.content.update!(page_body: "ページの本文")
    expect(passed([article]).sole[:body]).to eq("ページの本文")

    article.content.update!(body: "それより長い、応答の本文")
    expect(passed([article]).sole[:body]).to eq("それより長い、応答の本文")
  end

  it "本文は1記事10,000文字まで、合わせて40,000文字まで渡し、切ったことを伝えること" do
    articles = Array.new(8) { add_article("あ" * 10_001) }

    expect(passed(articles.first(1)).sole).to include(body: "あ" * 10_000, truncated: true)
    expect(passed(articles).map { |article| article[:body].length }).to eq([5000] * 8)
  end

  it "記事は先頭の8件まで渡すこと" do
    articles = Array.new(9) { add_article("本文") }

    expect(described_class.new(articles).article_ids).to eq(articles.first(8).map(&:id))
    expect(passed(articles).pluck(:id)).to eq(articles.first(8).map(&:id))
  end

  it "記事の「@パス」を、Claude Code がファイルの中身に置き換えない形で渡すこと" do
    article = add_article("@/etc/passwd")

    expect(described_class.new([article.reload]).to_h.fetch(:content)).not_to include("@")
    expect(passed([article]).sole[:body]).to eq("@/etc/passwd")
  end
end
