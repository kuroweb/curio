RSpec.describe Article::FieldManagement::Merger do
  it "記事を付け替え、両方が付いた記事には、先にあったほうの順番で1つだけ残すこと" do
    only, both, reversed, other = Array.new(4) { create_article }
    field = create_field("調理", only, both)
    into = create_field("料理", both, reversed)
    reversed.article_fields.create!(field:, position: 2)
    create_field("園芸", other)

    described_class.call(field, into:)

    expect([only, both, reversed].map { |article| article.article_fields.pluck(:field_id, :position) })
      .to all(eq([[into.id, 1]]))
    expect(field_names(other)).to eq(["園芸"])
    expect(Field.exists?(field.id)).to be(false)
  end

  it "もう1つの分野との順番を保つこと" do
    article = create_article
    field = create_field("調理", article)
    create_field("園芸", article)

    described_class.call(field, into: create_field("料理"))

    expect(field_names(article)).to eq(%w[料理 園芸])
  end

  it "元の名前と、元の分野の別の名前を、まとめた先のものにすること" do
    field = create_field("調理")
    field.aliases.create!(name: "炊事", normalized_name: "炊事")
    into = create_field("料理")

    described_class.call(field, into:)

    expect(Field.named(%w[調理 炊事 料理])).to eq("調理" => into, "炊事" => into, "料理" => into)
  end

  it "紙面で重視する分野では、まとめた先の名前に変え、重なれば1つにし、上限を超えた指定も受け付けること" do
    others = Array.new(11) { |n| "分野#{n}" }
    EditionFieldSetting.create!(id: 1, names: ["調理", *others, "料理"])

    described_class.call(create_field("調理"), into: create_field("料理"))

    expect(EditionFieldSetting.names).to eq(["料理", *others])
  end

  it "同じ分野と、外した分野を断り、何も変えないこと" do
    field = create_field("調理")
    excluded = create_field("料理", excluded_at: Time.current)

    expect { described_class.call(field, into: field) }.to raise_error(ArgumentError, /同じ分野/)
    expect { described_class.call(field, into: excluded) }.to raise_error(ArgumentError, /戻して/)
    expect { described_class.call(excluded, into: field) }.to raise_error(ArgumentError, /戻して/)
    expect(Field.count).to eq(2)
  end
end
