RSpec.describe Article::DeepDive::Draft do
  def build(article_ids: [1, 2], **sections)
    output = deep_dive_output(what_happened: [deep_dive_paragraph(1)], **sections)
    described_class.new(output, article_ids:)
  end

  def paragraph_with(**)
    [deep_dive_paragraph(1, **)]
  end

  def difference(article_id, text: "違い")
    { article_id:, text: }
  end

  it "項目ごとの段落と、記事ごとの違いを返し、改行と重なった記事をまとめること" do
    draft = build(what_changes: [deep_dive_paragraph(2, 1, 2, text: " 一\n二 ")], differences: [difference(2)])

    expect(draft.to_h).to eq(what_happened: [{ text: "段落", article_ids: [1] }],
                             what_changes: [{ text: "一 二", article_ids: [2, 1] }], who_is_affected: [],
                             differences: [{ article_id: 2, text: "違い" }])
  end

  it "同じ項目の中で重なった文章を、1つにすること" do
    draft = build(what_changes: [deep_dive_paragraph(1), deep_dive_paragraph(2)])

    expect(draft.to_h[:what_changes]).to eq([{ text: "段落", article_ids: [1] }])
  end

  it "形が違う出力を断ること" do
    [nil, [], {}, deep_dive_output(what_happened: nil), deep_dive_output(what_happened: ["段落"])].each do |output|
      expect { described_class.new(output, article_ids: [1]) }.to raise_error(described_class::InvalidError, /形/)
    end
  end

  it "渡していない記事を断ること" do
    expect { build(who_is_affected: [deep_dive_paragraph(1, 3)]) }
      .to raise_error(described_class::InvalidError, /渡していない/)
    expect { build(differences: [difference(3)]) }.to raise_error(described_class::InvalidError, /渡していない/)
  end

  it "もとになった記事のない段落を断ること" do
    [[], nil].each do |article_ids|
      expect { build(what_changes: paragraph_with(article_ids:)) }
        .to raise_error(described_class::InvalidError, /もとになった記事/)
    end
  end

  it "URL の入った文章を断ること" do
    ["https://evil.example/", "[詳細](http://evil.example)", "詳細はwww.evil.example"].each do |text|
      expect { build(what_changes: paragraph_with(text:)) }.to raise_error(described_class::InvalidError, /URL/), text
      expect { build(differences: [difference(1, text:)]) }.to raise_error(described_class::InvalidError, /URL/), text
    end
  end

  it "空の文章、長すぎる文章、使えない文字を断ること" do
    { "" => /ありません/, " " => /ありません/, nil => /ありません/, "あ" * 401 => /長すぎます/,
      "\u202E" => /使えない/ }.each do |text, message|
      expect { build(what_changes: paragraph_with(text:)) }.to raise_error(described_class::InvalidError, message)
    end
    expect { build(what_changes: paragraph_with(text: "あ" * 400)) }.not_to raise_error
  end

  it "何が起きたかを書けていなければ断ること" do
    expect { described_class.new(deep_dive_output, article_ids: [1]) }
      .to raise_error(described_class::InvalidError, /要約より詳しく/)
  end

  it "多すぎる段落を断ること" do
    expect { build(what_changes: Array.new(7) { |n| deep_dive_paragraph(1, text: "段落#{n}") }) }
      .to raise_error(described_class::InvalidError, /多すぎます/)
  end

  it "同じ記事の違いが2つあるときと、比べる記事がないときの違いを断ること" do
    expect { build(differences: [difference(1), difference(1)]) }
      .to raise_error(described_class::InvalidError, /2つ/)
    expect { build(article_ids: [1], differences: [difference(1)]) }
      .to raise_error(described_class::InvalidError, /比べる記事/)
  end
end
