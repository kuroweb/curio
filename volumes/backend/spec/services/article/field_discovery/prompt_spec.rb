RSpec.describe Article::FieldDiscovery::Prompt do
  def add_article(**digest)
    create_article(title: "Ruby Released").tap { |article| ArticleDigest.create!(article:, **digest) }
  end

  def content(article, field_names: [], excluded_field_names: [])
    described_class.new([article], field_names:, excluded_field_names:).to_h.fetch(:content)
  end

  it "いまある分野、除外した分野と、記事の訳した題名と要点だけを渡すこと" do
    article = add_article(title: "Ruby リリース", summary: "記事の要点")
    ArticleContent.create!(article:, body: "本文")

    expect(content(article, field_names: %w[料理 園芸], excluded_field_names: ["天文"])).to eq(<<~TEXT.chomp)
      いまある分野:
      ["料理","園芸"]
      除外した分野:
      ["天文"]
      記事:
      [{"id":#{article.id},"title":"Ruby リリース","summary":"記事の要点"}]
    TEXT
  end

  it "訳した題名がなければ元の題名を、「@パス」を置き換えられない形で渡すこと" do
    article = add_article(summary: "@/etc/passwd")

    expect(content(article, field_names: ["@/etc/hosts"])).to include("Ruby Released").and(exclude("@"))
  end
end
