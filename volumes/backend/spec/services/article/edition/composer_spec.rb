RSpec.describe Article::Edition::Composer do
  let(:source) { create_source }
  let(:morning) { Time.utc(2026, 1, 1, 21) }
  let(:edition) { Edition.sole }

  before do
    travel_to(morning)
    stub_llm_env
  end

  def stub_llm(*responses)
    stub_request(:post, LlmHelper::MESSAGES_URL).to_return(*responses)
  end

  def add_article
    create_article(source, published_at: 1.hour.ago)
  end

  it "紙面を組み、モデル、指示文の版、トークン数、費用を残すこと" do
    article = add_article
    stub_llm(llm_message(edition_output(front: edition_topic(article.id))))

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
    request = stub_llm(llm_message(edition_output(dropped: [article.id])))
    described_class.call
    add_article

    described_class.call

    expect(request).to have_been_requested.once
    expect(edition.edition_articles.sole.article).to eq(article)
  end

  it "次の日は、前の紙面の候補を除いて組むこと" do
    article = add_article
    stub_llm(llm_message(edition_output(dropped: [article.id])))
    described_class.call
    travel_to(morning + 1.day)
    added = add_article
    stub_llm(llm_message(edition_output(main: [edition_topic(added.id)])))

    described_class.call

    expect(Edition.order(:issued_on).last.edition_articles.map(&:article)).to eq([added])
  end

  it "候補がなければ、LLM を呼ばずに、話題のない紙面にすること" do
    described_class.call

    expect(edition).to be_published
    expect(LlmCall.count).to eq(0)
  end

  it "API キーか上限額がなければ LLM を呼ばず、設定したあとに組むこと" do
    article = add_article
    [{ api_key: nil }, { limit: nil }].each do |env|
      stub_llm_env(**env)
      described_class.call
      expect(edition.reload).to be_not_configured
    end
    stub_llm_env
    stub_llm(llm_message(edition_output(dropped: [article.id])))

    described_class.call

    expect(edition.reload).to be_published
  end

  it "最大の見積もりが残りの上限額を超えるなら、LLM を呼ばないこと" do
    add_article
    stub_llm_env(limit: "0.1")

    described_class.call

    expect(edition).to be_limit_reached
    expect(LlmCall.count).to eq(0)
  end

  it "前の呼び出しの費用も上限額に数え、費用が分からなければ確保した額を数えること" do
    add_article
    stub_llm_env(limit: "0.3")
    request = stub_request(:post, LlmHelper::MESSAGES_URL).to_timeout

    2.times { described_class.call }

    expect(edition).to be_limit_reached
    expect(edition.llm_calls.sole).to have_attributes(cost_usd: nil, reserved_usd: be_between(0.16, 0.2))
    expect(request).to have_been_requested.once
  end

  it "検査に通らなければ組み直し、通った結果で紙面にすること" do
    article = add_article
    stub_llm(llm_message(edition_output), llm_message(edition_output(dropped: [article.id])))

    described_class.call
    expect(edition).to be_composing
    described_class.call

    expect(edition.reload).to be_published
    expect(edition.llm_calls.order(:id).pluck(:error)).to eq(["抜けた記事があります", nil])
  end

  it "3回失敗したら、その日はあきらめること" do
    add_article
    request = stub_llm(llm_error(529), llm_message("{}", stop_reason: "max_tokens"), llm_message("{"))

    2.times { described_class.call }
    expect(edition).to be_composing
    described_class.call
    expect(edition.reload).to be_failed
    described_class.call

    expect(request).to have_been_requested.times(3)
    expect(edition.llm_calls.order(:id).pluck(:cost_usd)).to eq([0, BigDecimal("0.007"), BigDecimal("0.007")])
  end

  it "3回目の失敗でも、ほかの呼び出しの途中なら、あきらめないこと" do
    add_article
    stub_request(:post, LlmHelper::MESSAGES_URL).to_return do
      2.times { edition.llm_calls.create!(model: "a", prompt_version: "a", reserved_usd: 0.1) }
      llm_error(529)
    end

    described_class.call

    expect(edition.reload).to be_composing
  end

  it "あきらめた日の記事を、次の紙面の候補にすること" do
    article = add_article
    Edition.create!(issued_on: DailyPick.today, status: :failed)
    travel_to(morning + 1.day)
    stub_llm(llm_message(edition_output(dropped: [article.id])))

    described_class.call

    expect(EditionArticle.sole.article).to eq(article)
  end

  it "呼び出しの途中なら待ち、途中で止まったまま10分が過ぎたら組み直すこと" do
    article = add_article
    running = Edition.create!(issued_on: DailyPick.today, status: :composing)
    running.llm_calls.create!(model: "a", prompt_version: "a", reserved_usd: 0.1)
    request = stub_llm(llm_message(edition_output(dropped: [article.id])))

    described_class.call
    expect(request).not_to have_been_requested

    travel_to(morning + 11.minutes)
    described_class.call
    expect(running.reload).to be_published
  end

  it "想定外のエラーでも、呼び出しを終わったことにしてから、エラーを伝えること" do
    add_article
    allow(Llm::Client).to receive(:new).and_wrap_original do |original, **arguments|
      original.call(**arguments).tap { |client| allow(client).to receive(:call).and_raise(NoMethodError) }
    end

    expect { described_class.call }.to raise_error(NoMethodError)
    expect(LlmCall.sole).to have_attributes(error: /想定外/, finished_at: Time.current)
  end

  it "ログに、記事の本文と API キーを出さないこと", :json_log do
    ArticleContent.create!(article: add_article, body: "秘密の本文")
    stub_llm(llm_error(401))

    lines = capture_json_log { described_class.call }.to_json

    expect(lines).to include("HTTP 401").and(exclude("秘密の本文")).and(exclude("test-key"))
  end
end
