RSpec.describe "/api/v1/article/editions/:issued_on/topics/:topic_id/deep_dive", type: :request do
  let(:date) { Date.new(2026, 1, 2) }
  let(:source) { create_source }
  let(:articles) { Array.new(2) { create_article(source) } }
  let(:edition_topic) { create_edition_topic(*articles, issued_on: date) }

  def add_deep_dive(*articles)
    ids = articles.map(&:id)
    edition_topic.create_deep_dive!(deep_dive_output(
                                      what_happened: [deep_dive_paragraph(*ids.reverse)],
                                      differences: ids.reverse.map { |article_id| { article_id:, text: "違い" } }
                                    ))
  end

  def path(issued_on: date, topic_id: edition_topic.id)
    "/api/v1/article/editions/#{issued_on}/topics/#{topic_id}/deep_dive"
  end

  it "GET は、話題と深掘りを、話題の記事の順で返すこと" do
    add_deep_dive(*articles)
    ids = articles.map(&:id)

    get path

    assert_schema_conform(200)
    expect(response.parsed_body).to match(
      "topic" => include("id" => edition_topic.id, "headline" => "見出し", "has_deep_dive" => true,
                         "articles" => ids.map { |id| include("id" => id) }),
      "what_happened" => [{ "text" => "段落", "article_ids" => ids }], "what_changes" => [], "who_is_affected" => [],
      "differences" => ids.map { |article_id| { "article_id" => article_id, "text" => "違い" } }
    )
  end

  it "GET は、話題の記事に要点を付けて返すこと" do
    add_deep_dive(*articles)
    articles[0].create_digest!(title: "訳した題名", summary: "記事の要点")

    get path

    assert_schema_conform(200)
    expect(response.parsed_body["topic"]["articles"].pluck("digest"))
      .to eq([{ "title" => "訳した題名", "summary" => "記事の要点" }, nil])
  end

  it "GET は、情報源と一緒に消えた記事を指さないこと" do
    other = create_source(url: "https://example.org/feed")
    articles[0] = create_article(other)
    add_deep_dive(*articles)
    Source::Remover.call(other)

    get path

    assert_schema_conform(200)
    expect(response.parsed_body).to include(
      "what_happened" => [{ "text" => "段落", "article_ids" => [articles[1].id] }],
      "differences" => [{ "article_id" => articles[1].id, "text" => "違い" }]
    )
  end

  it "GET は、深掘りのない話題、違う日付、ない話題、記事がすべて消えた話題なら、404 を返すこと" do
    get path
    assert_schema_conform(404)

    add_deep_dive(*articles)
    Edition.create!(issued_on: date + 1, status: :published)
    [path(issued_on: date + 1), path(issued_on: date + 2), path(topic_id: 0)].each do |missing|
      get missing
      assert_schema_conform(404)
    end

    Source::Remover.call(source)
    get path
    assert_schema_conform(404)
  end

  it "紙面の話題は、深掘りを読めるかを返すこと" do
    add_deep_dive(*articles)
    create_edition_topic(create_article(source), issued_on: date)

    get "/api/v1/article/editions/#{date}"

    assert_schema_conform(200)
    expect(response.parsed_body["topics"].pluck("has_deep_dive")).to eq([true, false])
  end
end
