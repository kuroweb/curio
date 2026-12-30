RSpec.describe Article::DigestBatch::Prompt do
  let(:article) { create_article(title: "題名") }

  def content(field_names: [])
    described_class.new([article.reload], field_names:).to_h.fetch(:content)
  end

  def material
    JSON.parse(content.split("\n").last, symbolize_names: true).sole
  end

  it "題名と、長いほうの本文の先頭2000文字を渡すこと" do
    ArticleContent.create!(article:, body: "短い本文", page_body: "あ\n#{'い' * 3000}")

    expect(material).to eq(id: article.id, title: "題名", body: "あ #{'い' * 1998}")
  end

  it "本文がなければ冒頭の文章を渡すこと" do
    ArticlePreview.create!(article:, excerpt: "冒頭")

    expect(material[:body]).to eq("冒頭")
  end

  it "本文も冒頭の文章もなければ、題名だけを渡すこと" do
    expect(material).to eq(id: article.id, title: "題名", body: nil)
  end

  it "記事の「@パス」を、Claude Code がファイルの中身に置き換えない形で渡すこと" do
    ArticleContent.create!(article:, body: "@/etc/passwd")

    expect(content(field_names: ["@/etc/hosts"])).not_to include("@")
    expect(material[:body]).to eq("@/etc/passwd")
  end

  it "題名の訳より先に、要点を書かせること" do
    schema = described_class.new([article], field_names: []).to_h.fetch(:schema)
    digest = schema.dig(:properties, :digests, :items)

    expect(digest[:properties].keys).to eq(%i[id summary title kind fields])
  end

  it "種類の説明と、分野の名前に使わない言葉を、種類の定義から書くこと" do
    system = described_class.new([], field_names: []).to_h.fetch(:system)

    expect(system).to include("  - tool: ツール・作品。道具、ライブラリ、作品の紹介。新しい版の知らせは「リリース」にする\n")
    expect(system).to include("リリース、障害、脆弱性、ニュース、")
  end

  it "いまある分野を渡し、分野が増えてもプロンプトの版を変えないこと" do
    expect(content(field_names: %w[料理 園芸])).to include(%(["料理","園芸"]))
    expect(described_class.new([], field_names: ["料理"]).version).to eq(described_class.new([], field_names: []).version)
  end
end
