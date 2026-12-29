RSpec.describe Article::FieldDiscovery::Runner do
  let(:evening) { Time.utc(2026, 1, 2, 12, 45) }
  let(:calls) { LlmCall.where(purpose: "article_field_discovery").order(:id) }

  before do
    travel_to(evening)
    stub_llm_env
    settle_edition
  end

  def settle_edition
    Edition.create!(issued_on: Edition.today, status: :published)
  end

  def add_article(*sources, labeled_at: Time.current, **attributes)
    create_article(*sources, **attributes).tap do |article|
      ArticleDigest.create!(article:, summary: "記事の要点", finished_at: Time.current, labeled_at:)
    end
  end

  def add_field(name, article)
    Field.create!(name:, normalized_name: Field.normalize(name)).tap do |field|
      article.article_fields.create!(field:, position: 1)
    end
  end

  def discovered(fields)
    llm_result({ fields: fields.map { |name, articles| { name:, article_ids: articles.map(&:id) } } })
  end

  it "2記事以上に当たる新しい分野だけを足して、その記事に付け、呼び出しを記録すること" do
    articles = Array.new(3) { add_article }
    stub_llm(discovered("料理" => articles.first(2), "園芸" => [articles.last]))

    described_class.call

    expect(Field.pluck(:name)).to eq(["料理"])
    expect(articles.map { |article| article.fields.map(&:name) }).to eq([["料理"], ["料理"], []])
    expect(calls.sole).to have_attributes(edition: nil, model: "claude-sonnet-5-6", prompt_version: /\A\h{12}\z/,
                                          input_tokens: 1000, output_tokens: 500, error: nil, finished_at: Time.current)
  end

  it "いまある分野が返った記事には、1つの記事だけでもその分野を付けること" do
    field = add_field("料理", add_article)
    article, = Array.new(2) { add_article }
    stub_llm(discovered("料理" => [article]))

    described_class.call

    expect(article.fields).to eq([field])
  end

  it "ラベルを付け終えて分野が付かなかった、公開から7日以内の記事だけを渡すこと" do
    articles = Array.new(2) { add_article }
    add_field("料理", add_article(title: "分野のある記事"))
    add_article(title: "ラベルがまだの記事", labeled_at: nil)
    add_article(title: "古い記事", published_at: 8.days.ago)
    stub_llm(discovered({}))

    described_class.call

    materials = JSON.parse(claude_received("input").split("\n").last)
    expect(materials.pluck("id")).to match_array(articles.map(&:id))
  end

  it "失敗しても1日に1回だけ呼び、次の日に同じ記事を渡し直すこと" do
    articles = Array.new(2) { add_article }
    stub_llm(llm_error(429, "rate_limit_error"), discovered("料理" => articles))

    2.times { described_class.call }
    expect(claude_call_count).to eq(1)
    expect(calls.sole).to have_attributes(error: /429/, finished_at: Time.current)

    travel_to(evening + 1.day)
    settle_edition
    described_class.call
    expect(articles.first.fields.map(&:name)).to eq(["料理"])
  end

  it "トークンがないとき、記事が1つだけのとき、分野が上限に達したとき、紙面が決まる前は、LLM を呼ばないこと" do
    stub_llm(discovered({}))
    add_article
    described_class.call

    add_article
    stub_llm_env(token: "")
    described_class.call

    stub_llm_env
    stub_const("Article::DigestBatch::FieldRegistry::LIMIT", 0)
    described_class.call

    stub_const("Article::DigestBatch::FieldRegistry::LIMIT", 30)
    Edition.sole.composing!
    described_class.call

    expect(claude_call_count).to eq(0)
    expect(LlmCall.count).to eq(0)
  end

  it "渡していない記事が返ったら、分野を足さずに失敗とすること" do
    article, = Array.new(2) { add_article }
    other = create_article
    stub_llm(discovered("料理" => [article, other]))

    described_class.call

    expect(Field.count).to eq(0)
    expect(calls.sole.error).to include("渡していない")
  end

  it "LLM を待つ間に消された記事を除き、残りの記事に分野を付けること" do
    removed, *kept = Array.new(3) { |n| add_article(create_source(url: "https://example.org/#{n}")) }
    stub_llm(discovered("料理" => [removed, *kept]))
    allow(Llm::Client).to receive(:new).and_wrap_original do |original, **arguments|
      Source::Remover.call(removed.entries.sole.source)
      original.call(**arguments)
    end

    described_class.call

    expect(ArticleField.pluck(:article_id)).to match_array(kept.map(&:id))
  end

  it "想定外のエラーでも、呼び出しを終わったことにしてから、エラーを伝えること" do
    2.times { add_article }
    allow(Llm::Client).to receive(:new).and_raise(NoMethodError)

    expect { described_class.call }.to raise_error(NoMethodError)
    expect(calls.sole).to have_attributes(error: /想定外/, finished_at: Time.current)
  end

  it "外した分野だけが付いた記事も渡し、外した分野は返っても付けず、戻せるように残すこと" do
    articles = Array.new(2) { add_article }
    excluded = create_field("料理", *articles, excluded_at: Time.current)
    stub_llm(discovered("料理" => articles, "園芸" => articles))

    described_class.call

    expect(claude_received("input")).to include(%(外した分野:\n["料理"]))
    expect(articles.map { |article| field_names(article) }).to eq([["園芸"], ["園芸"]])
    excluded.update!(excluded_at: nil)
    expect(articles.map { |article| field_names(article) }).to eq([%w[園芸 料理], %w[園芸 料理]])
  end

  it "変える前の名前が返ったら、変えた先の分野を付けること" do
    articles = Array.new(2) { add_article }
    field = create_field("調理", create_article)
    Article::FieldManagement::Renamer.call(field, "料理")
    stub_llm(discovered("調理" => articles))

    described_class.call

    expect(articles.map { |article| field_names(article) }).to eq([["料理"], ["料理"]])
    expect(Field.count).to eq(1)
  end

  it "LLM を待つ間に外した分野は付けず、まとめた分野は、まとめた先を付けること" do
    articles = Array.new(2) { add_article }
    excluded, merged, into = %w[天文 調理 料理].map { |name| create_field(name, create_article) }
    stub_llm(discovered("天文" => articles, "調理" => articles))
    allow(Article::DigestBatch::FieldRegistry).to receive(:call).and_wrap_original do |original, *arguments|
      original.call(*arguments).tap do
        Article::FieldManagement::ExclusionWriter.call(excluded, excluded: true)
        Article::FieldManagement::Merger.call(merged, into:)
      end
    end

    described_class.call

    expect(articles.map { |article| field_names(article) }).to eq([["料理"], ["料理"]])
  end
end
