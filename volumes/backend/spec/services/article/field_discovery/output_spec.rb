RSpec.describe Article::FieldDiscovery::Output do
  def items(*fields)
    described_class.new({ fields: }, article_ids: [1, 2, 3]).items.map(&:to_h)
  end

  def field(name, *article_ids)
    { name:, article_ids: }
  end

  it "分野ごとの記事を、記事ごとの2つまでの分野に直すこと" do
    result = items(field("料理", 1, 2, 2), field("園芸 入門", 1), field("天文", 1), field("空", *[]))

    expect(result).to eq([{ article_id: 1, fields: ["料理", "園芸 入門"] }, { article_id: 2, fields: ["料理"] }])
  end

  it "使えない名前だけを捨て、表記だけが違う名前は1つにすること" do
    result = items(field(" ", 1), field("あ" * 21, 1), field("文字\u{FFFD}け", 1), field(1, 1), field("ニュース", 1),
                   field("脆弱性", 1), field("Ｃｏｏｋ", 1), field("cook", 1))

    expect(result).to eq([{ article_id: 1, fields: ["Ｃｏｏｋ"] }])
  end

  it "形か記事の番号がおかしければ、すべて拒むこと" do
    ["a", { fields: "a" }, { fields: ["a"] }, { fields: [{ name: "料理" }] }].each do |output|
      expect { described_class.new(output, article_ids: [1]) }.to raise_error(described_class::InvalidError, /形/)
    end
    expect { items(field("料理", 1), field("園芸", 4)) }.to raise_error(described_class::InvalidError, /渡していない/)
  end
end
