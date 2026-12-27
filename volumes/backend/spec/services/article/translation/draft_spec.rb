RSpec.describe Article::Translation::Draft do
  let(:body) { "## Usage\n```\nrun\n```\n- See https://example.com/a.\n| Name | A \\| B |\n| --- | --- |" }
  let(:lines) { ["[1] ## 使い方", "[3] - https://example.com/a を見る。", "[4] | 名前 | A \\| B |"] }

  def translate(*lines)
    described_class.new(lines.join("\n"), source: Article::Translation::SourceText.new(body)).to_h[:body]
  end

  def error(*)
    translate(*)
    nil
  rescue Article::ReadingAid::InvalidError => e
    e.message
  end

  it "原文と同じ行の並びにし、コードと記号だけの行は原文のまま残すこと" do
    expect(translate(*lines)).to eq(
      "## 使い方\n```\nrun\n```\n- https://example.com/a を見る。\n| 名前 | A \\| B |\n| --- | --- |"
    )
  end

  it "LLM がコードを返しても、原文のコードを使うこと" do
    expect(translate(lines[0], "[2] ```", "rm -rf", "```", *lines[1..])).to eq(translate(*lines))
  end

  it "LLM が見出しや箇条書きの記号を変えても、原文の記号を使うこと" do
    expect(translate("[1] # 使い方", "[3] https://example.com/a を見る。", lines[2]))
      .to include("## 使い方\n").and(include("\n- https"))
  end

  it "番号で始まる見出しで、LLM が見出しの記号を落としても、番号を残すこと" do
    source = Article::Translation::SourceText.new("## 1. Usage")

    expect(described_class.new("[1] 1. 使い方", source:).to_h[:body]).to eq("## 1. 使い方")
  end

  it "段落の訳が見出しや箇条書きの印と同じ文字で始まるときだけ、行頭に \\ を付けること" do
    source = Article::Translation::SourceText.new("\\1. January\n\\2. February\n\\# of users\nIn 2026. Yes")
    output = "[1] 1. 一月\n[2] 2. 二月\n[3] 利用者の数\n[4] 2026. そうだ"

    expect(described_class.new(output, source:).to_h[:body]).to eq("\\1. 一月\n\\2. 二月\n利用者の数\n\\2026. そうだ")
  end

  it "文字の向きを変える文字と制御文字を除くこと" do
    expect(translate("[1] ## 使\u202Eい方\u0007", *lines[1..])).to start_with("## 使い方\n")
  end

  it "「@」を書き換えて渡した \\u0040 が戻っていなければ「@」に戻し、原文に元からある行はそのまま残すこと" do
    source = Article::Translation::SourceText.new("Open @/etc/hosts.\nWrite \\u0040 here.")
    output = "[1] \\u0040/etc/hosts を開く。\n[2] ここに \\u0040 と書く。"

    expect(described_class.new(output, source:).to_h[:body]).to eq("@/etc/hosts を開く。\nここに \\u0040 と書く。")
  end

  it "行が抜けるか、増えるか、入れ替わるか、途中で分かれていれば、使わないこと" do
    expect(error(*lines[0..1])).to eq("訳していない行があります")
    expect(error("[1]", *lines[1..])).to eq("訳していない行があります")
    [[*lines, "[9] 追加"], [lines[1], lines[0], lines[2]], [*lines, lines[2]], ["以下が訳です", *lines],
     [lines[0], "続き", *lines[1..]]].each do |changed|
      expect(error(*changed)).to eq("訳の行が原文と合いません")
    end
  end

  it "表の列の数が変わっていれば、使わないこと" do
    expect(error(*lines[0..1], "[4] | 名前 |")).to eq("表の列が原文と合いません")
  end

  it "原文にない URL か、長い文が足されていれば、使わないこと" do
    expect(error("[1] ## 使い方 https://evil.example.com/", *lines[1..])).to eq("原文にない URL があります")
    expect(error("[1] ## #{'使い方' * 30}", *lines[1..])).to eq("原文にない文があります")
  end

  it "日本語になっていなければ、使わないこと" do
    expect(error("[1] ## Usage", "[3] - See https://example.com/a.", "[4] | Name | A \\| B |")).to eq("日本語になっていません")
  end
end
