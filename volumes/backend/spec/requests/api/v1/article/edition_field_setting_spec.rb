RSpec.describe "/api/v1/article/edition_field_setting", type: :request do
  let(:path) { "/api/v1/article/edition_field_setting" }
  let(:headers) { { "Sec-Fetch-Site" => "same-origin" } }

  def update_names(names)
    put path, params: { names: }, headers:, as: :json
  end

  def save_names(names)
    EditionFieldSetting.create!(id: EditionFieldSetting::SINGLETON_ID, names:)
  end

  it "GET は、指定していなければ空の配列を返すこと" do
    get path

    assert_schema_conform(200)
    expect(response.parsed_body).to eq("names" => [])
  end

  it "PUT は、空白を整えて渡した順に保存し、何度変えても1行だけを持つこと" do
    update_names(["料理"])

    update_names([" 手芸 ", "", "　", "Ruby \n on  Rails", "料理"])

    assert_schema_conform(200)
    expect(response.parsed_body).to eq("names" => ["手芸", "Ruby on Rails", "料理"])
    expect(EditionFieldSetting.count).to eq(1)
    get path
    expect(response.parsed_body).to eq("names" => ["手芸", "Ruby on Rails", "料理"])
  end

  it "PUT は、全角と半角、大文字と小文字、空白だけが違う名前を、先のものにまとめること" do
    update_names(["Web 開発", "ＷＥＢ開発", "web　開発", "AI"])

    assert_schema_conform(200)
    expect(response.parsed_body).to eq("names" => ["Web 開発", "AI"])
  end

  it "PUT は、空の配列なら指定をやめること" do
    update_names(["料理"])

    update_names([])

    assert_schema_conform(200)
    expect(response.parsed_body).to eq("names" => [])
  end

  it "PUT は、記事の分野が一覧になくても保存し、記事の分野を足さないこと" do
    expect { update_names(["料理"]) }.not_to change(Field, :count)

    assert_schema_conform(200)
    expect(response.parsed_body).to eq("names" => ["料理"])
  end

  it "PUT は、20文字の名前を10個まで保存し、超えたら 400 を返して、いまの指定を変えないこと" do
    names = Array.new(10) { |index| index.to_s * 20 }
    update_names(names)
    assert_schema_conform(200)

    [[*names, "料理"], ["あ" * 21]].each do |invalid|
      update_names(invalid)

      assert_response_schema_confirm(400)
    end
    expect(EditionFieldSetting.names).to eq(names)
  end

  it "PUT は、名前の並びでなければ 400 を返し、いまの指定を変えないこと" do
    update_names(["料理"])

    [nil, "手芸", [1], [["手芸"]], { a: "手芸" }].each do |invalid|
      update_names(invalid)

      assert_response_schema_confirm(400)
    end
    expect(EditionFieldSetting.names).to eq(["料理"])
  end

  it "PUT は、前から20文字を超えている名前を残したまま、ほかの名前を足せること" do
    save_names(["あ" * 21])

    update_names(["あ" * 21, "料理"])

    assert_schema_conform(200)
    expect(response.parsed_body).to eq("names" => ["あ" * 21, "料理"])
  end

  it "PUT は、前から10個を超えていても、外すことはでき、足すことはできないこと" do
    names = Array.new(12) { |index| "分野#{index}" }
    save_names(names)

    update_names(names.drop(1))
    assert_schema_conform(200)
    update_names([*names.drop(2), "料理"])

    assert_schema_conform(400)
    expect(EditionFieldSetting.names).to eq(names.drop(1))
  end
end
