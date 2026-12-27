RSpec.describe Article::DigestBatch::Prompt do
  let(:article) { create_article(title: "題名") }

  def material
    content = described_class.new([article.reload]).to_h.fetch(:content)
    JSON.parse(content.delete_prefix("記事:\n"), symbolize_names: true).sole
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

    expect(described_class.new([article.reload]).to_h.fetch(:content)).not_to include("@")
    expect(material[:body]).to eq("@/etc/passwd")
  end
end
