RSpec.describe "/api/v1/article/edition_field_setting", type: :request do
  let(:path) { "/api/v1/article/edition_field_setting" }
  let(:headers) { { "Sec-Fetch-Site" => "same-origin" } }

  def update_fields(fields)
    put path, params: { fields: }, headers:, as: :json
  end

  it "GET は、画面でも環境変数でも指定していなければ、どちらも null を返すこと" do
    stub_llm_env

    get path

    assert_schema_conform(200)
    expect(response.parsed_body).to eq("fields" => nil, "default_fields" => nil)
  end

  it "PUT は、空白を整えて保存し、何度変えても1行だけを持ち、環境変数の指定とは別に返すこと" do
    stub_llm_env(fields: "園芸")
    update_fields("料理")

    update_fields(" 料理、\n 手芸 ")

    assert_schema_conform(200)
    expect(response.parsed_body).to eq("fields" => "料理、 手芸", "default_fields" => "園芸")
    expect(EditionFieldSetting.count).to eq(1)
    get path
    expect(response.parsed_body).to eq("fields" => "料理、 手芸", "default_fields" => "園芸")
  end

  it "PUT は、空なら画面での指定をやめること" do
    stub_llm_env(fields: "園芸")
    update_fields("料理")

    update_fields(" ")

    assert_schema_conform(200)
    expect(response.parsed_body).to eq("fields" => nil, "default_fields" => "園芸")
  end

  it "PUT は、200文字を超えるか、文字でなければ 400 を返し、いまの指定を変えないこと" do
    update_fields("あ" * 200)
    assert_schema_conform(200)

    ["あ" * 201, nil, ["料理"], { a: 1 }].each do |fields|
      update_fields(fields)

      assert_response_schema_confirm(400)
    end
    expect(EditionFieldSetting.fields).to eq("あ" * 200)
  end
end
