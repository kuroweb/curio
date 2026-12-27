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
end
