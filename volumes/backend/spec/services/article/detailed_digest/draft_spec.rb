RSpec.describe Article::DetailedDigest::Draft do
  def error(**)
    described_class.new(detailed_digest_output(**))
    nil
  rescue Article::ReadingAid::InvalidError => e
    e.message
  end

  it "箇条書き、新しいこと、言葉の補足を、空白を整えて返すこと" do
    output = detailed_digest_output(points: %W[要点\n1 要点2 要点3], novelty: "新しい ",
                                    terms: Array.new(4) { |n| { term: "語#{n}", description: "説明" } })

    expect(described_class.new(output).to_h)
      .to eq(points: ["要点 1", "要点2", "要点3"], novelty: "新しい",
             terms: Array.new(3) { |n| { term: "語#{n}", description: "説明" } })
  end

  it "新しいことが空なら、書いていないものとして扱うこと" do
    expect(described_class.new(detailed_digest_output(novelty: "")).to_h[:novelty]).to be_nil
  end

  it "箇条書きが少なすぎるか、多すぎれば、使わないこと" do
    expect(error(points: %w[要点1 要点2])).to eq("要点より詳しく書けることがありません")
    expect(error(points: Array.new(6) { |n| "要点#{n}" })).to eq("箇条書きが多すぎます")
  end

  it "長すぎる文、URL、使えない文字、空の文があれば、使わないこと" do
    expect(error(novelty: "あ" * 201)).to eq("文章が長すぎます")
    expect(error(novelty: "https://example.com を見る")).to eq("文章に URL があります")
    expect(error(novelty: "文\u202E字")).to eq("文章に使えない文字があります")
    expect(error(terms: [{ term: "語", description: "" }])).to eq("文章がありません")
  end

  it "形が違えば、使わないこと" do
    expect { described_class.new({ points: "a" }) }.to raise_error(Article::ReadingAid::InvalidError, "出力の形が違います")
    expect(error(terms: ["語"])).to eq("出力の形が違います")
  end
end
