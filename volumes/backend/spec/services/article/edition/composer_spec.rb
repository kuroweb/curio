RSpec.describe Article::Edition::Composer do
  let(:source) { create_source }
  let(:morning) { Time.utc(2026, 1, 1, 21) }
  let(:edition) { Edition.sole }

  before do
    travel_to(morning)
    stub_llm_env
  end

  def add_article
    create_article(source, published_at: 1.hour.ago)
  end

  it "紙面を組み、モデル、プロンプトの版、トークン数、費用を残すこと" do
    article = add_article
    stub_llm(llm_result(edition_output(front: edition_topic(article.id))))

    described_class.call

    expect(edition).to have_attributes(status: "published", issued_on: Date.new(2026, 1, 2))
    expect(edition.topics.sole).to have_attributes(section: "front", headline: "見出し", articles: [article])
    expect(edition.llm_calls.sole)
      .to have_attributes(model: "claude-sonnet-5-6", prompt_version: /\A\h{12}\z/, input_tokens: 1000,
                          output_tokens: 500, cost_usd: BigDecimal("0.007"), error: nil, finished_at: Time.current)
  end

  it "朝6時（日本時間）より前は、何もしないこと" do
    add_article
    travel_to(morning - 1.second)

    described_class.call

    expect(Edition.count).to eq(0)
  end

  it "組み終えた日に2回動いても、新しい記事が届いても、組み直さないこと" do
    article = add_article
    stub_llm(llm_result(edition_output(dropped: [article.id])))
    described_class.call
    add_article

    described_class.call

    expect(claude_call_count).to eq(1)
    expect(edition.edition_articles.sole.article).to eq(article)
  end

  it "次の日は、前の紙面の候補を除いて組むこと" do
    article = add_article
    stub_llm(llm_result(edition_output(dropped: [article.id])))
    described_class.call
    travel_to(morning + 1.day)
    added = add_article
    stub_llm(llm_result(edition_output(main: [edition_topic(added.id)])))

    described_class.call

    expect(Edition.order(:issued_on).last.edition_articles.map(&:article)).to eq([added])
  end

  it "候補がなければ LLM を呼ばず、記事が届いたあとに組むこと" do
    described_class.call
    expect(edition).to be_no_candidates
    expect(LlmCall.count).to eq(0)
    travel_to(morning + 5.minutes)
    article = add_article
    stub_llm(llm_result(edition_output(main: [edition_topic(article.id)])))

    described_class.call

    expect(edition.reload).to be_published
    expect(edition.topics.sole.articles).to eq([article])
  end

  it "記事があっても、候補の期間に入るものがなければ、組まないこと" do
    create_article(source, published_at: 25.hours.ago)

    described_class.call

    expect(edition).to be_no_candidates
    expect(LlmCall.count).to eq(0)
  end

  it "候補もトークンもなければ、トークンがないことを残し、設定したあとに候補がないことを残すこと" do
    stub_llm_env(token: "")
    described_class.call
    expect(edition).to be_not_configured
    stub_llm_env

    described_class.call

    expect(edition.reload).to be_no_candidates
  end

  it "候補がなくなっても、あきらめた結果と、呼び出しの途中の状態を変えないこと" do
    failed = Edition.create!(issued_on: Edition.today, status: :failed)
    described_class.call
    expect(failed.reload).to be_failed

    travel_to(morning + 1.day)
    running = Edition.create!(issued_on: Edition.today, status: :composing)
    running.llm_calls.create!(model: "a", prompt_version: "a")
    described_class.call

    expect(running.reload).to be_composing
  end

  it "候補が1件だけの日も、短い紙面を組むこと" do
    article = add_article
    stub_llm(llm_result(edition_output(briefs: [edition_topic(article.id).slice(:headline, :article_ids)])))

    described_class.call

    expect(edition).to be_published
    expect(edition.topics.sole).to have_attributes(section: "brief", articles: [article])
  end

  it "トークンがなければ LLM を呼ばず、設定したあとに組むこと" do
    article = add_article
    stub_llm(llm_result(edition_output(dropped: [article.id])))
    stub_llm_env(token: "")
    described_class.call
    expect(edition).to be_not_configured
    expect(claude_call_count).to eq(0)
    stub_llm_env

    described_class.call

    expect(edition.reload).to be_published
  end

  it "検査に通らなければ組み直し、通った結果で紙面にすること" do
    article = add_article
    stub_llm(llm_result(edition_output), llm_result(edition_output(dropped: [article.id])))

    described_class.call
    expect(edition).to be_composing
    described_class.call

    expect(edition.reload).to be_published
    expect(edition.llm_calls.order(:id).pluck(:error)).to eq(["抜けた記事があります", nil])
  end

  it "3回失敗したら、その日はあきらめること" do
    add_article
    stub_llm(llm_error(429, "rate_limit_error"), llm_result(nil), llm_result({}))

    2.times { described_class.call }
    expect(edition).to be_composing
    described_class.call
    expect(edition.reload).to be_failed
    described_class.call

    expect(claude_call_count).to eq(3)
    expect(edition.llm_calls.order(:id).pluck(:error)).to match([/429/, /structured output/, /形が違います/])
  end

  it "3回目の失敗でも、ほかの呼び出しの途中なら、あきらめないこと" do
    add_article
    allow(Llm::Client).to receive(:new) do
      2.times { edition.llm_calls.create!(model: "a", prompt_version: "a") }
      raise Llm::Error, "失敗"
    end

    described_class.call

    expect(edition.reload).to be_composing
  end

  it "あきらめた日の記事のうち、24時間以内のものだけを、次の紙面の候補にすること" do
    add_article
    Edition.create!(issued_on: Edition.today, status: :failed)
    travel_to(morning + 1.day)
    article = create_article(source, published_at: 23.hours.ago)
    stub_llm(llm_result(edition_output(dropped: [article.id])))

    described_class.call

    expect(Edition.published.sole.edition_articles.sole.article).to eq(article)
  end

  it "呼び出しの途中なら待ち、途中で止まったまま10分が過ぎたら組み直すこと" do
    article = add_article
    running = Edition.create!(issued_on: Edition.today, status: :composing)
    running.llm_calls.create!(model: "a", prompt_version: "a")
    stub_llm(llm_result(edition_output(dropped: [article.id])))

    described_class.call
    expect(claude_call_count).to eq(0)

    travel_to(morning + 11.minutes)
    described_class.call
    expect(running.reload).to be_published
  end

  it "同じ日付を手動で組み直している間は待ち、止まったまま30分が過ぎたら組むこと" do
    article = add_article
    EditionRecomposition.create!(issued_on: Edition.today, started_at: Time.current)
    stub_llm(llm_result(edition_output(dropped: [article.id])))

    described_class.call
    expect(claude_call_count).to eq(0)

    travel_to(morning + 31.minutes)
    described_class.call
    expect(edition.reload).to be_published
  end

  it "手動の組み直しの回数を、3回の上限に数えないこと" do
    article = add_article
    3.times { LlmCall.create!(purpose: "edition_recomposition", model: "a", prompt_version: "a") }
    stub_llm(llm_result(edition_output(dropped: [article.id])))

    described_class.call

    expect(edition).to be_published
  end

  it "想定外のエラーでも、呼び出しを終わったことにしてから、エラーを伝えること" do
    add_article
    allow(Llm::Client).to receive(:new).and_wrap_original do |original, **arguments|
      original.call(**arguments).tap { |client| allow(client).to receive(:call).and_raise(NoMethodError) }
    end

    expect { described_class.call }.to raise_error(NoMethodError)
    expect(LlmCall.sole).to have_attributes(error: /想定外/, finished_at: Time.current)
  end

  it "その日をあきらめたときに、error のログを1回だけ出すこと", :json_log do
    add_article
    stub_llm(llm_error(429, "rate_limit_error"))

    lines = capture_json_log { 4.times { described_class.call } }

    expect(lines.pluck(:level)).to eq(%w[warn warn warn error])
    expect(lines.last[:msg]).to include("2026-01-02 の紙面をあきらめました")
  end

  it "ログに、記事の本文とトークンを出さないこと", :json_log do
    ArticleContent.create!(article: add_article, body: "秘密の本文")
    stub_llm(llm_error(401, "authentication_error"))

    lines = capture_json_log { described_class.call }.to_json

    expect(lines).to include("401 authentication_error").and(exclude("秘密の本文")).and(exclude("test-token"))
  end
end
