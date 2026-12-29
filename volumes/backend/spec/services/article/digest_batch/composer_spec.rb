RSpec.describe Article::DigestBatch::Composer do
  let(:source) { create_source }
  let(:morning) { Time.utc(2026, 1, 1, 21, 30) }
  let(:calls) { LlmCall.where(purpose: "article_digest").order(:id) }

  before do
    travel_to(morning)
    stub_llm_env
  end

  def settle_edition(status = :published)
    Edition.create!(issued_on: Edition.today, status:)
  end

  def add_article(title: "Ruby Released")
    create_article(source, title:).tap { |article| ArticleContent.create!(article:, body: "秘密の本文") }
  end

  def digests(*articles, **attributes)
    llm_result({ digests: articles.map do |article|
      { id: article.id, title: nil, summary: "記事の要点", kind: nil, fields: [] }.merge(attributes)
    end })
  end

  it "要点を残して検索できるようにし、呼び出しを記録すること" do
    settle_edition
    article = add_article
    stub_llm(digests(article, title: "Ruby リリース"))

    described_class.call

    expect(article.digest).to have_attributes(title: "Ruby リリース", summary: "記事の要点", attempt_count: 1,
                                              finished_at: Time.current)
    expect(Article::Search::Timeline.call(query: "要点").articles).to eq([article])
    expect(calls.sole).to have_attributes(edition: nil, model: "claude-sonnet-5-6", prompt_version: /\A\h{12}\z/,
                                          input_tokens: 1000, output_tokens: 500, error: nil, finished_at: Time.current)
  end

  it "その日の紙面が決まるまで待ち、紙面をあきらめた日は書くこと" do
    article = add_article
    stub_llm(digests(article))

    described_class.call
    edition = settle_edition(:composing)
    described_class.call
    expect(claude_call_count).to eq(0)

    edition.failed!
    described_class.call
    expect(article.reload.digest.summary).to eq("記事の要点")
  end

  it "紙面の候補がない間は、待たずに書くこと" do
    settle_edition(:no_candidates)
    article = add_article
    stub_llm(digests(article))

    described_class.call

    expect(article.digest.summary).to eq("記事の要点")
  end

  it "朝の紙面を組む前は、紙面の候補の記事に書くこと" do
    travel_to(Time.utc(2026, 1, 1, 20, 20))
    article = add_article
    article.update!(published_at: 1.hour.ago, posted_at: 1.hour.ago)
    stub_llm(digests(article))

    described_class.call

    expect(article.digest).to have_attributes(summary: "記事の要点", labeled_at: Time.current)
    expect(Edition.count).to eq(0)
  end

  it "トークンか、書く記事がなければ、LLM を呼ばないこと" do
    settle_edition
    stub_llm(llm_result({}))
    described_class.call
    add_article
    stub_llm_env(token: "")

    described_class.call

    expect(claude_call_count).to eq(0)
    expect(LlmCall.count).to eq(0)
  end

  it "使えなかった要点の記事だけを、次に渡し直すこと" do
    settle_edition
    good, bad = Array.new(2) { add_article }
    stub_llm(digests(good), digests(bad))

    described_class.call
    expect(bad.digest).to have_attributes(summary: nil, attempt_count: 1, finished_at: nil)
    described_class.call

    expect(bad.digest.reload).to have_attributes(summary: "記事の要点", attempt_count: 2)
    expect(good.digest.attempt_count).to eq(1)
  end

  it "材料が足りないとされた記事は、渡し直さないこと" do
    settle_edition
    article = add_article
    stub_llm(digests(article, summary: nil))

    2.times { described_class.call }

    expect(claude_call_count).to eq(1)
    expect(article.digest).to have_attributes(summary: nil, finished_at: Time.current)
  end

  it "失敗した分も含めて1日の上限までにし、次の日にまた呼ぶこと" do
    stub_const("#{described_class}::DAILY_LIMIT", 2)
    settle_edition
    article = add_article
    calls.create!(model: "a", prompt_version: "a", error: "失敗", finished_at: Time.current, created_at: 4.hours.ago)
    stub_llm(digests)

    2.times { described_class.call }
    expect(claude_call_count).to eq(1)

    travel_to(morning + 1.day)
    settle_edition
    described_class.call
    expect(claude_call_count).to eq(2)
    expect(article.digest.attempt_count).to eq(2)
  end

  it "呼び出しに失敗したら、次の呼び出しまで3時間あけること" do
    settle_edition
    article = add_article
    stub_llm(llm_error(429, "rate_limit_error"), digests(article))

    described_class.call
    travel_to(morning + 170.minutes)
    described_class.call
    expect(claude_call_count).to eq(1)
    expect(article.digest.attempt_count).to eq(1)

    travel_to(morning + 181.minutes)
    described_class.call
    expect(article.digest.reload.summary).to eq("記事の要点")
  end

  it "朝の紙面を組む前の失敗では、次の呼び出しまであけないこと" do
    travel_to(Time.utc(2026, 1, 1, 20, 20))
    article = add_article
    article.update!(published_at: 1.hour.ago, posted_at: 1.hour.ago)
    stub_llm(llm_error(429, "rate_limit_error"))

    described_class.call
    travel_to(Time.utc(2026, 1, 1, 20, 45))
    described_class.call
    expect(claude_call_count).to eq(2)

    travel_to(morning)
    settle_edition
    described_class.call
    expect(claude_call_count).to eq(3)
  end

  it "呼び出しの途中なら待ち、途中で止まったまま10分が過ぎたら呼ぶこと" do
    settle_edition
    article = add_article
    calls.create!(model: "a", prompt_version: "a")
    stub_llm(digests(article))

    described_class.call
    expect(claude_call_count).to eq(0)

    travel_to(morning + 11.minutes)
    described_class.call
    expect(article.digest.summary).to eq("記事の要点")
  end

  it "LLM を待つ間に消された記事を除き、残りの要点を残すこと" do
    settle_edition
    kept = add_article
    removed = create_article(create_source(url: "https://example.org/feed"))
    ArticleContent.create!(article: removed, body: "本文")
    stub_llm(digests(removed, kept))
    allow(Llm::Client).to receive(:new).and_wrap_original do |original, **arguments|
      Source::Remover.call(removed.entries.sole.source)
      original.call(**arguments)
    end

    described_class.call

    expect(ArticleDigest.sole).to have_attributes(article: kept, summary: "記事の要点")
  end

  it "想定外のエラーでも、呼び出しを終わったことにしてから、エラーを伝えること" do
    settle_edition
    add_article
    allow(Llm::Client).to receive(:new).and_raise(NoMethodError)

    expect { described_class.call }.to raise_error(NoMethodError)
    expect(calls.sole).to have_attributes(error: /想定外/, finished_at: Time.current)
  end

  it "失敗のログに、記事の本文とトークンを出さないこと", :json_log do
    settle_edition
    add_article
    stub_llm(llm_error(401, "authentication_error"), llm_result({ digests: [] }))

    lines = capture_json_log do
      described_class.call
      travel_to(morning + 181.minutes)
      described_class.call
    end.to_json

    expect(lines).to include("401 authentication_error").and(include("要点を使えなかった記事"))
                                                        .and(exclude("秘密の本文")).and(exclude("test-token"))
  end

  it "要点と同じ呼び出しで、種類と分野を残すこと" do
    settle_edition
    articles = Array.new(2) { add_article }
    stub_llm(digests(*articles, kind: "guide", fields: %w[料理 園芸]))

    described_class.call

    expect(claude_call_count).to eq(1)
    articles.each do |article|
      expect(article.digest).to have_attributes(kind: "guide", labeled_at: Time.current)
      expect(article.fields.map(&:name)).to eq(%w[料理 園芸])
    end
  end

  it "要点を書き終えた記事には、要点を変えずにラベルだけを付けること" do
    settle_edition
    article = add_article
    field = Field.create!(name: "料理", normalized_name: "料理")
    create_article(title: "レシピ").article_fields.create!(field:, position: 1)
    ArticleDigest.create!(article:, summary: "前の要点", finished_at: 1.day.ago)
    stub_llm(digests(article, kind: "news", fields: ["料理"]))

    2.times { described_class.call }

    expect(claude_call_count).to eq(1)
    expect(article.digest).to have_attributes(summary: "前の要点", finished_at: 1.day.ago, kind: "news")
    expect(article.fields.map(&:name)).to eq(["料理"])
  end

  it "外した分野は、LLM が書いても付けないこと" do
    settle_edition
    articles = Array.new(2) { add_article }
    create_field("料理", create_article, excluded_at: Time.current)
    stub_llm(digests(*articles, kind: "news", fields: %w[料理 園芸]))

    described_class.call

    expect(articles.map { |article| field_names(article) }).to eq([["園芸"], ["園芸"]])
    expect(claude_received("input")).to include(%(外した分野:\n["料理"]))
  end

  it "まとめて無くなった名前と、まとめた先の名前を LLM が書いたら、まとめた先を1つだけ付けること" do
    settle_edition
    article = add_article
    into = create_field("料理", create_article)
    Article::FieldManagement::Merger.call(create_field("調理", create_article), into:)
    stub_llm(digests(article, kind: "news", fields: %w[調理 料理]))

    described_class.call

    expect(article.fields).to eq([into])
    expect(Field.pluck(:name)).to eq(["料理"])
  end
end
