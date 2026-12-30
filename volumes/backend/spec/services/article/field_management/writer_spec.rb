RSpec.describe Article::FieldManagement::Writer do
  it "名前の空白を整えて足すこと" do
    described_class.call(Field.new, { name: "  Home  Cooking " })

    expect(Field.sole).to have_attributes(name: "Home Cooking", normalized_name: "homecooking", excluded: false)
  end

  it "空、長すぎる名前、制御文字を含む名前を断ること" do
    { nil => /入力/, " " => /入力/, "あ" * 21 => /20文字/, "料\u0000理" => /使えない文字/ }.each do |name, message|
      expect { described_class.call(Field.new, { name: }) }.to raise_error(ArgumentError, message)
    end
    expect(Field.count).to eq(0)
  end

  it "種類と同じ名前は、足すときも変えるときも断ること" do
    field = create_field("料理")

    [Field.new, field].each do |target|
      expect { described_class.call(target, { name: "ﾆｭｰｽ" }) }.to raise_error(ArgumentError, /種類の名前/)
    end
    expect(Field.sole.name).to eq("料理")
  end

  it "名前を変えても、付いた記事を引き継ぎ、紙面で重視する分野を変えないこと" do
    article = create_article
    EditionFieldSetting.create!(id: 1, names: ["料理"])

    described_class.call(create_field("料理", article), { name: "食" })

    expect(field_names(article)).to eq(["食"])
    expect(EditionFieldSetting.names).to eq(["料理"])
  end

  it "同じ分野の表記だけを変えられること" do
    field = create_field("Home Cooking")

    described_class.call(field, { name: "home cooking" })

    expect(field.reload.name).to eq("home cooking")
  end

  it "除外すると記事のラベルから消え、戻すと元の順番で出ること" do
    article = create_article
    field = create_field("料理", article)
    create_field("園芸", article)

    described_class.call(field, { excluded: true })
    expect(field_names(article)).to eq(["園芸"])

    described_class.call(field, { excluded: false })
    expect(field_names(article)).to eq(%w[料理 園芸])
  end
end
