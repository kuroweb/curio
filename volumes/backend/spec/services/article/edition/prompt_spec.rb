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

  it "分野を環境変数から system prompt に入れ、system prompt が変わると版も変わること" do
    stub_llm_env
    default = described_class.new([])
    expect(default.to_h.fetch(:system)).to include("分野は、候補の情報源と記事から読み取ります。")
    version = default.version

    stub_llm_env(fields: "料理")
    prompt = described_class.new([])

    expect(prompt.to_h.fetch(:system)).to include("分野は「料理」です。")
    expect(prompt.version).to match(/\A\h{12}\z/).and(satisfy { |value| value != version })
  end
end
