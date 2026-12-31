RSpec.describe "/api/v1/article/tabs", type: :request do
  let(:path) { "/api/v1/article/tabs" }
  let(:headers) { { "Sec-Fetch-Site" => "same-origin" } }

  def tab(name, id: nil, fields: [], sources: [])
    { id:, name:, field_ids: fields.map(&:id), source_ids: sources.map(&:id) }
  end

  def update_tabs(*tabs)
    put path, params: { tabs: }, headers:, as: :json
  end

  def tabs
    get path
    assert_schema_conform(200)
    response.parsed_body["tabs"]
  end

  it "GET は、タブがなければ空の配列を返すこと" do
    create_field("料理")

    expect(tabs).to eq([])
  end

  it "PUT は、渡した順に作り、中身の ID と名前を返すこと" do
    cooking, craft = %w[料理 手芸].map { |name| create_field(name) }
    source = create_source(name: "暮らし通信")

    update_tabs(tab(" 暮らし  全般 ", fields: [cooking, craft], sources: [source]), tab("手しごと", fields: [craft]))

    assert_schema_conform(200)
    created = response.parsed_body["tabs"]
    expect(created).to match(
      [{ "id" => Integer, "name" => "暮らし 全般",
         "fields" => [{ "id" => craft.id, "name" => "手芸" }, { "id" => cooking.id, "name" => "料理" }],
         "sources" => [{ "id" => source.id, "name" => "暮らし通信" }] },
       { "id" => Integer, "name" => "手しごと", "fields" => [{ "id" => craft.id, "name" => "手芸" }], "sources" => [] }]
    )
    expect(tabs).to eq(created)
  end

  it "PUT は、ID を保ったまま名前、順番、中身を変え、渡さなかったタブを消すこと" do
    cooking, craft = %w[料理 手芸].map { |name| create_field(name) }
    source = create_source
    first = create_tab("料理", fields: [cooking], sources: [source])
    second = create_tab("手芸", fields: [craft])
    removed = create_tab("園芸", fields: [cooking])

    update_tabs(tab("手芸", id: second.id, fields: [craft]), tab("手しごと", id: first.id, fields: [craft]))

    assert_schema_conform(200)
    expect(tabs.map { |tab| tab.values_at("id", "name") }).to eq([[second.id, "手芸"], [first.id, "手しごと"]])
    expect(first.reload).to have_attributes(fields: [craft], sources: [])
    expect(ArticleTab.exists?(removed.id)).to be(false)
  end

  it "PUT は、空の配列ならすべてのタブを消すこと" do
    create_tab(fields: [create_field("料理")], sources: [create_source])

    update_tabs

    assert_schema_conform(200)
    expect(tabs).to eq([])
  end

  it "PUT は、中身が空のタブと、同じ名前のタブも保存すること" do
    update_tabs(tab("暮らし"), tab("暮らし"))

    assert_schema_conform(200)
    expect(tabs.pluck("name")).to eq(%w[暮らし 暮らし])
  end

  it "PUT は、正しくない値に 400 を返し、いまのタブを変えないこと" do
    field = create_field("料理")
    excluded = create_field("占い", excluded: true)
    current = create_tab("暮らし", fields: [field])
    kept = tab("暮らし", id: current.id, fields: [field])

    [nil, "暮らし", [1], [kept, "手芸"], [kept, kept],
     [kept.merge(id: 0)], [kept.merge(id: [current.id])], [kept.merge(name: " ")], [kept.merge(name: "あ" * 21)],
     [kept.merge(name: "暮\u0000らし")], [kept.except(:field_ids)], [kept.merge(field_ids: ["料理"])],
     [kept.merge(field_ids: [field.id, field.id])], [kept.merge(field_ids: [excluded.id])],
     [kept.merge(source_ids: [0])], [kept.merge(name: "変更"), kept.merge(id: nil, source_ids: [0])]].each do |tabs|
      put(path, params: { tabs: }, headers:, as: :json)

      assert_response_schema_confirm(400)
    end
    expect(tabs).to eq([{ "id" => current.id, "name" => "暮らし",
                          "fields" => [{ "id" => field.id, "name" => "料理" }], "sources" => [] }])
  end

  it "除外したタグは中身から外れ、戻しても入らず、タブは残ること" do
    cooking, craft = %w[料理 手芸].map { |name| create_field(name) }
    create_tab("暮らし", fields: [cooking, craft])
    create_tab("料理", fields: [cooking])

    [true, false].each do |excluded|
      patch "/api/v1/article/managed_fields/#{cooking.id}", params: { excluded: }, headers:, as: :json
      expect(tabs.to_h { |tab| [tab["name"], tab["fields"].pluck("name")] }).to eq("暮らし" => ["手芸"], "料理" => [])
    end
  end
end
