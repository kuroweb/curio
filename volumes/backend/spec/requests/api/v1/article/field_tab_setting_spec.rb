RSpec.describe "/api/v1/article/field_tab_setting", type: :request do
  let(:path) { "/api/v1/article/field_tab_setting" }
  let(:headers) { { "Sec-Fetch-Site" => "same-origin" } }

  def update_tabs(*fields)
    put path, params: { field_ids: fields.map(&:id) }, headers:, as: :json
  end

  def tab_names
    get path
    assert_schema_conform(200)
    response.parsed_body["fields"].pluck("name")
  end

  it "GET は、指定していなければ空の配列を返すこと" do
    create_field("料理")

    expect(tab_names).to eq([])
  end

  it "PUT は、渡した順に保存し、ID と名前を返すこと" do
    cooking = create_field("料理")
    craft = create_field("手芸")

    update_tabs(craft, cooking)

    assert_schema_conform(200)
    expect(response.parsed_body["fields"]).to eq(
      [{ "id" => craft.id, "name" => "手芸" }, { "id" => cooking.id, "name" => "料理" }]
    )
    expect(tab_names).to eq(%w[手芸 料理])
  end

  it "PUT は、渡さなかった分野を外して順番を付け直し、空の配列なら指定をやめること" do
    cooking, craft, garden = %w[料理 手芸 園芸].map { |name| create_field(name) }
    update_tabs(cooking, craft)

    update_tabs(garden, cooking)
    expect(tab_names).to eq(%w[園芸 料理])

    update_tabs
    assert_schema_conform(200)
    expect(tab_names).to eq([])
  end

  it "最近の記事に付いていない分野も、選べて、返し続けること" do
    old = create_field("天文", created_at: 31.days.ago)

    update_tabs(old)

    expect(Field.active).to be_empty
    expect(tab_names).to eq(["天文"])
  end

  it "除外した分野は外れ、戻しても入らないこと" do
    cooking = create_field("料理")
    craft = create_field("手芸")
    update_tabs(cooking, craft)

    [true, false].each do |excluded|
      patch "/api/v1/article/managed_fields/#{cooking.id}", params: { excluded: }, headers:, as: :json
      expect(tab_names).to eq(["手芸"])
    end
  end

  it "PUT は、正しくない値に 400 を返し、いまの指定を変えないこと" do
    cooking = create_field("料理")
    excluded = create_field("占い", excluded: true)
    update_tabs(cooking)

    [nil, cooking.id, ["料理"], [[cooking.id]], [cooking.id, cooking.id], [excluded.id], [0]].each do |field_ids|
      put(path, params: { field_ids: }, headers:, as: :json)

      assert_response_schema_confirm(400)
    end
    expect(tab_names).to eq(["料理"])
  end
end
