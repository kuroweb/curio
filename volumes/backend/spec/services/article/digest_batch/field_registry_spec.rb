RSpec.describe Article::DigestBatch::FieldRegistry do
  def item(*fields)
    Article::DigestBatch::Output::Item.new(article_id: 1, title: nil, summary: nil, kind: nil, fields:)
  end

  def add_field(name, published_at:)
    Field.create!(name:, normalized_name: Field.normalize(name)).tap do |field|
      create_article(published_at:).article_fields.create!(field:, position: 1)
    end
  end

  it "表記の違いを除いて、いまある分野に揃えること" do
    field = add_field("Home Cooking", published_at: 1.day.ago)

    expect(described_class.call([item("ＨｏｍｅCooking"), item("home cooking")])).to eq("homecooking" => field)
    expect(Field.count).to eq(1)
  end

  it "2記事以上に付いた新しい分野だけを足すこと" do
    result = described_class.call([item("料理", "園芸"), item("料理")])

    expect(result.transform_values(&:name)).to eq("料理" => "料理")
    expect(Field.pluck(:name)).to eq(["料理"])
  end

  it "使われなくなった分野も、2記事以上に付いたときだけ、同じ分野として上限の中で戻すこと" do
    field = add_field("天文", published_at: 31.days.ago)

    expect(described_class.call([item("天文")])).to eq({})
    expect(described_class.call([item("天文"), item("天文")])).to eq("天文" => field)
    stub_const("#{described_class}::LIMIT", 0)
    expect(described_class.call([item("天文"), item("天文")])).to eq({})
  end

  it "上限を超えて足さず、多くの記事に付いた分野を先にすること" do
    stub_const("#{described_class}::LIMIT", 2)
    add_field("天文", published_at: 1.day.ago)

    described_class.call([item("料理", "園芸"), item("料理", "園芸"), item("園芸")])

    expect(Field.pluck(:name)).to contain_exactly("天文", "園芸")
  end

  it "30日の間、新しい記事に付いていない分野は、上限に数えないこと" do
    stub_const("#{described_class}::LIMIT", 1)
    add_field("天文", published_at: 31.days.ago)

    described_class.call([item("料理"), item("料理")])

    expect(Field.pluck(:name)).to contain_exactly("天文", "料理")
  end

  it "変える前の名前と、まとめて無くなった名前を、いまの分野として扱い、足さないこと" do
    field = add_field("料理", published_at: 1.day.ago)
    field.aliases.create!(name: "Home Cooking", normalized_name: "homecooking")

    expect(described_class.call([item("home cooking"), item("Home Cooking")])).to eq("homecooking" => field)
    expect(Field.count).to eq(1)
  end

  it "同じ分野の前の名前といまの名前を、1つの記事では1回と数えること" do
    field = add_field("料理", published_at: 31.days.ago)
    field.aliases.create!(name: "調理", normalized_name: "調理")

    expect(described_class.call([item("料理", "調理")])).to eq({})
    expect(described_class.call([item("料理"), item("調理")])).to eq("料理" => field, "調理" => field)
  end

  it "外した分野は、いくつの記事に書かれても戻さず、その別の名前でも付けないこと" do
    field = add_field("料理", published_at: 1.day.ago)
    field.update!(excluded_at: Time.current)
    field.aliases.create!(name: "調理", normalized_name: "調理")

    expect(described_class.call([item("料理", "調理"), item("料理", "調理")])).to eq({})
    expect(Field.sole).to be_excluded
  end

  it "外した分野を上限に数えないこと" do
    stub_const("#{described_class}::LIMIT", 1)
    add_field("天文", published_at: 1.day.ago).update!(excluded_at: Time.current)

    described_class.call([item("料理"), item("料理")])

    expect(Field.pluck(:name)).to contain_exactly("天文", "料理")
  end

  it "LLM に渡す名前では、外した分野を分け、最後に外したものから上限まで渡すこと" do
    stub_const("#{described_class}::EXCLUDED_NAMES_LIMIT", 1)
    add_field("天文", published_at: 1.day.ago)
    add_field("料理", published_at: 1.day.ago).update!(excluded_at: 2.days.ago)
    add_field("園芸", published_at: 1.day.ago).update!(excluded_at: 1.day.ago)

    expect(described_class.names).to eq(field_names: ["天文"], excluded_field_names: ["園芸"])
  end
end
