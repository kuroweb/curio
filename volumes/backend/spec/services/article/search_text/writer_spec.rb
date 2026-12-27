RSpec.describe Article::SearchText::Writer do
  let(:article) { create_article(title: "題") }

  it "題名、冒頭の文章、本文をまとめて残し、2回目は新しくすること" do
    ArticlePreview.create!(article:, excerpt: "冒")
    content = ArticleContent.create!(article:, body: "本")
    described_class.call(article)
    expect(ArticleSearchText.sole.body).to eq("題題\n冒冒\n本本")

    content.update!(body: "新")
    described_class.call(article)

    expect(ArticleSearchText.sole.body).to eq("題題\n冒冒\n新新")
  end

  it "要点と、訳した題名も残すこと" do
    ArticleDigest.create!(article:, title: "訳", summary: "要")
    described_class.call(article)

    expect(ArticleSearchText.sole.body).to eq("題題\n訳訳\n要要")
  end

  it "冒頭の文章と本文がない記事は、題名だけを残すこと" do
    described_class.call(article)

    expect(ArticleSearchText.sole.body).to eq("題題")
  end

  context "ほかの処理と同時に作るとき" do
    self.use_transactional_tests = false

    after { [ArticleSearchText, Article].each(&:delete_all) }

    it "先に作った処理の確定を待ち、失敗せずに1行にすること" do
      article.update!(title: "古")
      writer = nil

      ArticleSearchText.transaction do
        described_class.call(article)
        writer = Thread.new { ArticleSearchText.connection_pool.with_connection { described_class.call(article) } }
        Timeout.timeout(10) { sleep 0.1 until waiting_for_lock? }
        article.update!(title: "新")
      end

      expect { writer.value }.not_to raise_error
      expect(ArticleSearchText.sole.body).to eq("新新")
    end

    def waiting_for_lock?
      ArticleSearchText.uncached do
        ArticleSearchText.connection.select_value("SELECT EXISTS (SELECT 1 FROM pg_locks WHERE NOT granted)")
      end
    end
  end
end
