RSpec.describe Article::FieldManagement::ExclusionWriter do
  def label(article, *names)
    fields = names.index_with { |name| Field.find_by(name:) || create_field(name) }
    Article.transaction { Article::DigestBatch::FieldLabeler.call(article, names, registered: fields) }
  end

  it "外した2つの分野のどちらも、新しい分野が付いたあとに、空きがあれば戻せること" do
    article = create_article
    first, second = %w[料理 園芸].map { |name| create_field(name, article) }
    [first, second].each { |field| described_class.call(field, excluded: true) }
    label(article, "天文")

    described_class.call(second, excluded: false)
    expect(field_names(article)).to eq(%w[天文 園芸])

    described_class.call(first, excluded: false)
    expect(field_names(article)).to eq(%w[天文 園芸])
  end

  it "外している間に分野が2つ付いた記事には戻さず、ほかの記事には戻すこと" do
    full, other = Array.new(2) { create_article }
    field = create_field("料理", full, other)
    described_class.call(field, excluded: true)
    label(full, "天文", "園芸")

    described_class.call(field, excluded: false)

    expect(field_names(full)).to eq(%w[天文 園芸])
    expect(field_names(other)).to eq(["料理"])
  end
end
