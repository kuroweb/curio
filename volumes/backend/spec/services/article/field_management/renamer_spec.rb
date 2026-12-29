RSpec.describe Article::FieldManagement::Renamer do
  let(:article) { create_article }
  let(:field) { create_field("調理", article) }

  def aliases
    field.aliases.reload.map(&:name)
  end

  it "付いた記事を引き継ぎ、前の名前を別の名前として残すこと" do
    described_class.call(field, "  料理  と 食 ")

    expect(field_names(article)).to eq(["料理 と 食"])
    expect(field.reload.normalized_name).to eq("料理と食")
    expect(aliases).to eq(["調理"])
  end

  it "表記だけを変えたら、別の名前を足さないこと" do
    field = create_field("Home Cooking")

    described_class.call(field, "home cooking")

    expect(field.reload.name).to eq("home cooking")
    expect(FieldAlias.count).to eq(0)
  end

  it "続けて変えると前の名前をすべて残し、前の名前に戻すと、その名前だけを除くこと" do
    %w[料理 食 調理].each { |name| described_class.call(field, name) }

    expect(field.reload.name).to eq("調理")
    expect(aliases).to contain_exactly("料理", "食")
  end

  it "ほかの分野の前の名前に変えたら、その名前をこの分野のものにすること" do
    other = create_field("園芸")
    described_class.call(other, "庭")

    described_class.call(field, "園芸")

    expect(Field.named(["園芸"])).to eq("園芸" => field)
    expect(other.aliases.reload).to be_empty
  end

  it "空、長すぎる名前、制御文字を含む名前、ほかの分野と同じ名前を断り、何も変えないこと" do
    create_field("Home Cooking")
    create_field("園芸", excluded_at: Time.current)

    { " " => /入力/, "あ" * 21 => /20文字/, "料\u0000理" => /使えない文字/,
      "ｈｏｍｅcooking" => /「Home Cooking」はすでに/, "園芸" => /外した分野/ }.each do |name, message|
      expect { described_class.call(field, name) }.to raise_error(ArgumentError, message)
    end
    expect(field.reload.name).to eq("調理")
    expect(FieldAlias.count).to eq(0)
  end

  it "外した分野の名前は変えないこと" do
    field.update!(excluded_at: Time.current)

    expect { described_class.call(field, "料理") }.to raise_error(ArgumentError, /戻して/)
  end

  it "紙面で重視する分野にある同じ名前を、表記が違っても変え、ほかの名前と並びを残すこと" do
    field = create_field("Home Cooking")
    EditionFieldSetting.create!(id: 1, names: ["園芸", "home cooking", "天文"])

    described_class.call(field, "料理")

    expect(EditionFieldSetting.names).to eq(%w[園芸 料理 天文])
  end
end
