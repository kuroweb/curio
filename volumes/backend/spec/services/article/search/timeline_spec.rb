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

  describe "言葉での絞り込み" do
    def create_searchable(*sources, title: "題名", excerpt: nil, body: nil, **)
      create_article(*sources, title:, **).tap do |article|
        ArticlePreview.create!(article:, excerpt:)
        ArticleContent.create!(article:, body:) if body
        Article::SearchText::Writer.call(article)
      end
    end

    def found(query, **)
      described_class.call(query:, **).articles
    end

    it "題名、冒頭の文章、本文のどこにあっても見つけ、新しい順に返すこと" do
      title = create_searchable(title: "全文検索を試す", published_at: 3.days.ago)
      excerpt = create_searchable(excerpt: "社内の検索を作り直す", published_at: 1.day.ago)
      body = create_searchable(body: "索引と検索の話", published_at: 2.days.ago)
      create_searchable(body: "検証と索引")

      expect(found("検索")).to eq([excerpt, body, title])
    end

    it "空白で区切った言葉を、別々の場所でも、すべて含む記事に絞ること" do
      both = create_searchable(title: "Railsの更新", body: "索引の話")
      create_searchable(title: "Railsの更新")

      expect(found("rails　索引")).to eq([both])
    end

    it "英字の大文字と小文字、英数字とカタカナの全角と半角を区別しないこと" do
      article = create_searchable(title: "ＰｏｓｔｇｒｅＳＱＬ 18 のサーバー")

      %w[postgresql PostgreSQL １８ ｻｰﾊﾞｰ].each { |query| expect(found(query)).to eq([article]) }
    end

    it "英数字の言葉は、単語の先頭からだけ一致させること" do
      article = create_searchable(title: "最新AIエージェント")
      create_searchable(title: "He said it is available")

      expect(found("ai")).to eq([article])
      expect(found("aiエ")).to eq([article])
    end

    it "記号も文字のまま探すこと" do
      article = create_searchable(title: "Next.js 100%_\\ C++")
      create_searchable(title: "Next js 1000 C")

      ["next.js", "100%", "%_\\", "c++"].each { |query| expect(found(query)).to eq([article]) }
    end

    it "空白だけなら絞り込まないこと" do
      article = create_article

      expect(found(" 　")).to eq([article])
    end

    it "情報源、未読と組み合わせて絞り込むこと" do
      source = create_source
      article = create_searchable(source, title: "検索")
      create_searchable(source, title: "検索", read_at: Time.current)
      create_searchable(title: "検索")

      expect(found("検索", source_id: source.id.to_s, unread: true)).to eq([article])
    end

    it "新しい記事だけで1ページに足りないときも、古い記事まで探し、続きを抜けも重なりもなく返すこと" do
      stub_const("#{described_class}::RECENT_SIZE", 60)
      articles = Array.new(described_class::PAGE_SIZE + 20) { |index| create_searchable(title: "検索#{index}") }
      first = described_class.call(query: "検索")
      second = described_class.call(query: "検索", cursor: first.next_cursor)

      expect((first.articles + second.articles).map(&:id)).to eq(articles.map(&:id).reverse)
      expect(second.next_cursor).to be_nil
    end
  end

  it "種類と分野で絞り込むこと" do
    field = Field.create!(name: "料理", normalized_name: "料理")
    both = create_article(source, title: "両方")
    ArticleDigest.create!(article: both, kind: "guide")
    both.article_fields.create!(field:, position: 1)
    ArticleDigest.create!(article: create_article(source, title: "種類だけ"), kind: "guide")

    expect(titles(kind: "guide")).to contain_exactly("両方", "種類だけ")
    expect(titles(kind: "guide", field_id: field.id.to_s)).to eq(["両方"])
  end
end
