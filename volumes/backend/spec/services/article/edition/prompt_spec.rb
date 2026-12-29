RSpec.describe Article::Edition::Prompt do
  let(:article) do
    create_article(create_source(name: "Ruby"), title: "題名", published_at: Time.utc(2026, 1, 1, 15))
  end

  def candidate
    content = described_class.new([article.reload]).to_h.fetch(:content)
    JSON.parse(content.delete_prefix("紙面の候補:\n"), symbolize_names: true).sole
  end

  it "題名、情報源、日本時間の日時と、本文の先頭800文字を渡すこと" do
    ArticleContent.create!(article:, body: "あ\n#{'い' * 900}")

    expect(candidate).to eq(id: article.id, title: "題名", sources: ["Ruby"], published_at: "2026-01-02 00:00",
                            body: "あ #{'い' * 798}")
  end

  it "記事のページの本文のほうが長ければ、そちらを渡すこと" do
    ArticleContent.create!(article:, body: "要約", page_body: "ページの本文")

    expect(candidate[:body]).to eq("ページの本文")
  end

  it "本文がなければ冒頭の文章を、それもなければ空文字を渡すこと" do
    expect(candidate[:body]).to eq("")

    ArticlePreview.create!(article:, excerpt: "冒頭")
    expect(candidate[:body]).to eq("冒頭")
  end

  it "記事の「@パス」を、Claude Code がファイルの中身に置き換えない形で渡すこと" do
    ArticleContent.create!(article:, body: "@/etc/passwd")

    expect(described_class.new([article.reload]).to_h.fetch(:content)).not_to include("@")
    expect(candidate[:body]).to eq("@/etc/passwd")
  end

  it "指定した分野を system prompt に入れ、指定をやめると LLM に読み取らせ、system prompt が変わると版も変わること" do
    systems, versions = [%w[料理 手芸], []].map do |names|
      Article::EditionFieldSetting::Writer.call(names)
      prompt = described_class.new([])
      [prompt.to_h.fetch(:system), prompt.version]
    end.transpose

    expect(systems).to match([include("分野は「料理、手芸」です。"), include("分野は、候補の情報源と記事から読み取ります。")])
    expect(versions).to all(match(/\A\h{12}\z/))
    expect(versions.uniq.size).to eq(2)
  end

  it "分野の「@パス」を、Claude Code がファイルの中身に置き換えない形で渡すこと" do
    Article::EditionFieldSetting::Writer.call(["@/etc/passwd"])

    system = described_class.new([]).to_h.fetch(:system)

    expect(system).to include("分野は「＠/etc/passwd」です。")
    expect(system).not_to include("@")
  end

  it "組んでいる途中で画面の指定が変わっても、渡す system prompt と版が食い違わないこと" do
    prompt = described_class.new([])
    version = prompt.version
    system = prompt.to_h.fetch(:system)

    Article::EditionFieldSetting::Writer.call(["料理"])

    expect([prompt.version, prompt.to_h.fetch(:system)]).to eq([version, system])
  end
end
