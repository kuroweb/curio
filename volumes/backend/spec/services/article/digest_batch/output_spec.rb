RSpec.describe Article::DigestBatch::Output do
  let(:articles) do
    [create_article(title: "Ruby Released"), create_article(title: "記事")].each do |article|
      ArticleContent.create!(article:, body: "本文")
    end
  end
  let(:ids) { articles.map(&:id) }

  def digest(id, title: nil, summary: "記事の要点")
    { id:, title:, summary: }
  end

  def output(*digests)
    described_class.new({ digests: }, articles:)
  end

  it "要点を記事ごとに返し、材料が足りない記事も書き終えたものとして返すこと" do
    result = output(digest(ids[0], title: " Ruby リリース "), digest(ids[1], summary: nil))

    expect(result.items.map(&:to_h)).to eq([{ article_id: ids[0], title: "Ruby リリース", summary: "記事の要点" },
                                            { article_id: ids[1], title: nil, summary: nil }])
    expect(result.rejected_ids).to eq([])
  end

  it "要点がなくても、訳した題名は残すこと。題名だけを渡した記事では、要点を捨てること" do
    title_only = create_article(title: "Title Only")
    digests = [digest(ids[0], title: "訳した題名", summary: nil), digest(title_only.id, title: "題名だけ")]
    result = described_class.new({ digests: }, articles: [articles[0], title_only])

    expect(result.items.map { |item| [item.title, item.summary] }).to eq([["訳した題名", nil], ["題名だけ", nil]])
  end

  it "元の題名と同じ題名は、訳していないものとすること" do
    expect(output(digest(ids[1], title: "記事")).items.sole.title).to be_nil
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
end
