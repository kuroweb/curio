RSpec.describe Article::EditionRecomposition::Runner do
  let(:source) { create_source }
  let(:issued_on) { Date.new(2026, 1, 2) }
  let(:base_time) { Edition.opening_time(issued_on) }
  let(:recomposition) { EditionRecomposition.create!(issued_on:) }

  before do
    travel_to(base_time + 3.days)
    stub_llm_env
  end

  def add_article
    create_article(source, published_at: base_time - 1.hour)
  end

  def publish_with(article)
    create_edition_topic(article, issued_on:).tap { |topic| topic.update!(headline: "元の見出し") }
  end

  def add_call
    LlmCall.create!(purpose: "edition_recomposition", model: "a", prompt_version: "a")
  end

  it "紙面のない過去の日付なら、その日の朝6時までの候補で新しく作ること" do
    article = add_article
    create_article(source, published_at: base_time + 1.hour)
    stub_llm(llm_result(edition_output(front: edition_topic(article.id))))

    described_class.call(recomposition)

    expect(Edition.sole).to have_attributes(issued_on:, status: "published")
    expect(Edition.sole.edition_articles.map(&:article)).to eq([article])
    expect(recomposition.reload).to have_attributes(status: "succeeded", failure: nil)
    expect(LlmCall.sole).to have_attributes(purpose: "edition_recomposition", edition_id: nil, error: nil,
                                            output_tokens: 500, finished_at: Time.current)
  end

  it "紙面があれば、いまの候補も候補に戻して置き換えること" do
    article = add_article
    publish_with(article)
    stub_llm(llm_result(edition_output(main: [edition_topic(article.id, headline: "新しい見出し")])))

    described_class.call(recomposition)

    expect(Edition.sole.topics.sole).to have_attributes(headline: "新しい見出し", articles: [article])
  end

  it "朝にあきらめた日の紙面も、組めたら読めるようにすること" do
    article = add_article
    Edition.create!(issued_on:, status: :failed)
    stub_llm(llm_result(edition_output(dropped: [article.id])))

    described_class.call(recomposition)

    expect(Edition.sole).to be_published
  end

  it "後の日付の紙面を変えないこと" do
    article = add_article
    later = create_edition_topic(article, issued_on: issued_on + 1)
    stub_llm(llm_result(edition_output(main: [edition_topic(article.id)])))

    described_class.call(recomposition)

    expect(later.reload.articles).to eq([article])
  end

  it "LLM が失敗したら、元の紙面を残し、理由を残すこと" do
    publish_with(add_article)
    stub_llm(llm_error(429, "rate_limit_error"))

    described_class.call(recomposition)

    expect(Edition.sole).to be_published
    expect(Edition.sole.topics.sole.headline).to eq("元の見出し")
    expect(recomposition.reload).to have_attributes(status: "failed", failure: /429/)
  end

  it "紙面のない日付で失敗したら、紙面を作らないこと" do
    add_article
    stub_llm(llm_result({}))

    described_class.call(recomposition)

    expect(Edition.count).to eq(0)
    expect(recomposition.reload.failure).to eq("出力の形が違います")
  end

  it "保存の途中でエラーになったら、元の紙面を残し、エラーを伝えること" do
    article = add_article
    publish_with(article)
    stub_llm(llm_result(edition_output(main: [edition_topic(article.id)])))
    allow(EditionArticle).to receive(:insert_all!).and_raise(ActiveRecord::StatementInvalid)

    expect { described_class.call(recomposition) }.to raise_error(ActiveRecord::StatementInvalid)
    expect(Edition.sole.topics.sole.headline).to eq("元の見出し")
    expect(recomposition.reload.failure).to include("想定外")
  end

  it "候補がなければ、LLM を呼ばず、紙面を作りも置き換えもしないこと" do
    described_class.call(recomposition)

    expect(Edition.count).to eq(0)
    expect(LlmCall.count).to eq(0)
    expect(recomposition.reload.failure).to eq("候補の記事がありません")
  end

  it "トークンがなければ、LLM を呼ばず、理由を残すこと" do
    add_article
    stub_llm_env(token: "")

    described_class.call(recomposition)

    expect(LlmCall.count).to eq(0)
    expect(recomposition.reload.failure).to eq("Claude のトークンが設定されていません")
  end

  it "順番を待つ間に1日5回を使い切っていたら、LLM を呼ばないこと" do
    add_article
    5.times { add_call }

    described_class.call(recomposition)

    expect(claude_call_count).to eq(0)
    expect(recomposition.reload.failure).to include("1日5回まで")
  end

  it "30分より長く順番を待ったら、始めないこと" do
    add_article
    recomposition
    travel_to(31.minutes.from_now)

    described_class.call(recomposition)

    expect(LlmCall.count).to eq(0)
    expect(recomposition.reload.failure).to eq("途中で止まりました")
  end

  it "2回動いても、1回しか呼ばないこと" do
    article = add_article
    stub_llm(llm_result(edition_output(dropped: [article.id])))

    2.times { described_class.call(EditionRecomposition.find(recomposition.id)) }

    expect(claude_call_count).to eq(1)
  end

  it "残りの回数を、日本時間の日付が変わると戻し、ほかの用途の呼び出しは数えないこと" do
    6.times { add_call }
    LlmCall.create!(purpose: "article_digest", model: "a", prompt_version: "a")
    expect(described_class.remaining_count).to eq(0)

    travel_to(Edition.today.tomorrow.in_time_zone(Edition::TIME_ZONE))

    expect(described_class.remaining_count).to eq(5)
  end
end
