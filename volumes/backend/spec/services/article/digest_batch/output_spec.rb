RSpec.describe Article::DigestBatch::Output do
  let(:articles) do
    [create_article(title: "Ruby Released"), create_article(title: "記事")].each do |article|
      ArticleContent.create!(article:, body: "本文")
    end
  end
  let(:ids) { articles.map(&:id) }

  def digest(id, title: nil, summary: "記事の要点", kind: nil, fields: [])
    { id:, title:, summary:, kind:, fields: }
  end

  def output(*digests)
    described_class.new({ digests: }, articles:)
  end

  it "要点を記事ごとに返し、材料が足りない記事も書き終えたものとして返すこと" do
    result = output(digest(ids[0], title: " Ruby リリース "), digest(ids[1], summary: nil))

    expect(result.items.map(&:to_h)).to eq([{ article_id: ids[0], title: "Ruby リリース", summary: "記事の要点",
                                              kind: nil, fields: [] },
                                            { article_id: ids[1], title: nil, summary: nil, kind: nil, fields: [] }])
    expect(result.rejected_ids).to eq([])
  end

  it "要点がなくても、訳した題名は残すこと" do
    item = output(digest(ids[0], title: "訳した題名", summary: nil)).items.sole

    expect(item).to have_attributes(title: "訳した題名", summary: nil)
  end

  it "題名だけを渡した記事では、使えない要点でも要点だけを捨て、訳した題名は残すこと" do
    article = create_article(title: "Title Only")

    ["記事の要点", "In English", "あ" * 161].each do |summary|
      digests = [digest(article.id, title: "題名だけ", summary:)]

      expect(described_class.new({ digests: }, articles: [article]).items.sole)
        .to have_attributes(title: "題名だけ", summary: nil)
    end
  end

  it "元の題名と同じ題名は、訳していないものとすること" do
    expect(output(digest(ids[1], title: "記事")).items.sole.title).to be_nil
  end

  it "日本語の題名の記事では、返ってきた題名だけを捨て、要点は残すこと" do
    article = create_article(title: "日本語の題名")
    ArticleContent.create!(article:, body: "本文")

    ["言い換えた題名", "あ" * 151].each do |title|
      digests = [digest(article.id, title:)]

      expect(described_class.new({ digests: }, articles: [article]).items.sole)
        .to have_attributes(title: nil, summary: "記事の要点")
    end
  end

  it "使えない要点と、抜けた記事だけを除くこと" do
    [digest(ids[0], summary: " "), digest(ids[0], summary: "あ" * 161), digest(ids[0], summary: "In English"),
     digest(ids[0], summary: "文字\u{FFFD}け"), digest(ids[0], summary: 1), digest(ids[0], title: " "),
     digest(ids[0], title: "あ" * 151), nil].each do |invalid|
      result = output(*[invalid, digest(ids[1])].compact)

      expect(result.items.map(&:article_id)).to eq([ids[1]])
      expect(result.rejected_ids).to eq([ids[0]])
    end
  end

  it "形か記事の番号がおかしければ、すべて拒むこと" do
    expect { described_class.new("a", articles:) }.to raise_error(described_class::InvalidError, /形/)
    expect { described_class.new({ digests: ["a"] }, articles:) }.to raise_error(described_class::InvalidError, /形/)
    expect { output(digest(0)) }.to raise_error(described_class::InvalidError, /渡していない/)
    expect { output(digest(ids[0]), digest(ids[0])) }.to raise_error(described_class::InvalidError, /2回/)
  end

  it "種類と、2つまでの分野を返すこと" do
    item = output(digest(ids[0], kind: "guide", fields: ["料理", "園芸 入門", "天文"])).items.sole

    expect(item).to have_attributes(kind: "guide", fields: ["料理", "園芸 入門"])
  end

  it "要点を書き終えた記事では、使えない題名と要点が返っても、ラベルを使うこと" do
    ArticleDigest.create!(article: articles.first, finished_at: Time.current)
    item = output(digest(ids[0], title: "あ" * 151, summary: "In English", kind: "guide")).items.sole

    expect(item).to have_attributes(title: nil, summary: nil, kind: "guide")
  end

  it "使えない種類と分野だけを捨て、要点は残すこと" do
    fields = [" ", "あ" * 21, "文字\u{FFFD}け", 1, "ニュース", "脆弱性", "Ｃｏｏｋ", "cook"]
    item = output(digest(ids[0], kind: "unknown", fields:)).items.sole

    expect(item).to have_attributes(summary: "記事の要点", kind: nil, fields: ["Ｃｏｏｋ"])
  end
end
