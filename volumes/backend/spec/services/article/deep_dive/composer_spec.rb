RSpec.describe Article::DeepDive::Composer do
  let(:source) { create_source }
  let(:article) { create_article(source) }
  let(:edition_topic) { create_edition_topic(article) }
  let(:output) { deep_dive_output(what_happened: [deep_dive_paragraph(article.id)]) }

  before do
    freeze_time
    stub_llm_env
  end

  def add_body(article, length: 1000)
    ArticleContent.create!(article:, body: "あ" * length)
  end

  it "深掘りを残し、モデル、プロンプトの版、トークン数、費用を紙面の呼び出しとは別に残すこと" do
    add_body(article)
    stub_llm(llm_result(output))

    described_class.call(edition_topic)

    expect(edition_topic.reload.deep_dive)
      .to have_attributes(what_happened: [{ "text" => "段落", "article_ids" => [article.id] }], what_changes: [],
                          who_is_affected: [], differences: [])
    expect(edition_topic.llm_call)
      .to have_attributes(purpose: "topic_deep_dive", edition_id: nil, model: "claude-sonnet-5-6",
                          prompt_version: /\A\h{12}\z/, input_tokens: 1000, output_tokens: 500,
                          cost_usd: BigDecimal("0.007"), error: nil, finished_at: Time.current)
  end

  it "本文を合わせて1,000文字に満たなければ、LLM を呼ばないこと" do
    other = create_article(source)
    add_body(article, length: 500)
    add_body(other, length: 499)

    described_class.call(create_edition_topic(article, other, create_article(source)))

    expect(claude_call_count).to eq(0)
    expect(LlmCall.count).to eq(0)
  end

  it "本文を合わせて1,000文字あれば、本文のある記事だけを渡すこと" do
    other = create_article(source)
    [article, other].each { |target| add_body(target, length: 500) }
    stub_llm(llm_result(output))

    described_class.call(create_edition_topic(article, create_article(source), other))

    passed = JSON.parse(claude_received("input").delete_prefix("話題の記事:\n"))
    expect(passed.pluck("id")).to eq([article.id, other.id])
  end

  it "記事のページの本文も数え、どちらの本文もない記事は渡さないこと" do
    ArticleContent.create!(article:, page_body: "あ" * 1000)
    ArticleContent.create!(article: (empty = create_article(source)))
    stub_llm(llm_result(output))

    described_class.call(create_edition_topic(empty, article))

    expect(JSON.parse(claude_received("input").delete_prefix("話題の記事:\n")).pluck("id")).to eq([article.id])
  end

  it "2回動いても、1回しか呼ばないこと" do
    add_body(article)
    stub_llm(llm_result(output))

    2.times { described_class.call(EditionTopic.find(edition_topic.id)) }

    expect(claude_call_count).to eq(1)
  end

  it "組み直した紙面の話題は、朝の紙面の話題とは別に数え、1日5回までしか呼ばないこと" do
    add_body(article)
    stub_llm(llm_result(output))
    topics = Array.new(7) { |n| create_edition_topic(article, issued_on: Edition.today - n) }

    topics.first(6).each { |topic| described_class.call(topic, recomposed: true) }
    described_class.call(topics.last)

    expect(LlmCall.group(:purpose).count).to eq("recomposed_topic_deep_dive" => 5, "topic_deep_dive" => 1)
    expect(topics.map { |topic| topic.reload.deep_dive.present? }).to eq(([true] * 5) + [false, true])
  end

  it "朝の紙面の話題は、その日の深掘りが5回を超えても書くこと" do
    add_body(article)
    stub_llm(llm_result(output))
    5.times { LlmCall.create!(purpose: :topic_deep_dive, model: "a", prompt_version: "a") }

    described_class.call(edition_topic)

    expect(edition_topic.reload.deep_dive).to be_present
  end

  it "書いている間に、紙面の組み直しで話題が消えたら、理由を残して終えること" do
    add_body(article)
    client = instance_double(Llm::Client)
    allow(Llm::Client).to receive(:new).and_return(client)
    allow(client).to receive(:call) do
      empty = Article::Edition::CandidateSelector::Selection.new(articles: [], omitted_ids: [])
      Article::Edition::Publisher.call(edition_topic.edition, empty, replace: true)
      Llm::Client::Response.new(output:, input_tokens: 1, output_tokens: 1, cost_usd: 0)
    end

    described_class.call(edition_topic)

    expect(DeepDive.count).to eq(0)
    expect(LlmCall.sole).to have_attributes(error: /話題が消えました/, finished_at: Time.current)
  end

  it "検査に通らなければ保存せず、理由を残し、もう一度は呼ばないこと" do
    add_body(article)
    stub_llm(llm_result(deep_dive_output(what_happened: [deep_dive_paragraph(0)])))

    2.times { described_class.call(EditionTopic.find(edition_topic.id)) }

    expect(DeepDive.count).to eq(0)
    expect(claude_call_count).to eq(1)
    expect(LlmCall.sole).to have_attributes(error: "渡していない記事があります", output_tokens: 500,
                                            finished_at: Time.current)
  end

  it "想定外のエラーでも、呼び出しを終わったことにしてから、エラーを伝えること" do
    add_body(article)
    allow(Llm::Client).to receive(:new).and_raise(NoMethodError)

    expect { described_class.call(edition_topic) }.to raise_error(NoMethodError)
    expect(LlmCall.sole).to have_attributes(error: /想定外/, finished_at: Time.current)
  end

  it "失敗したときのログに、記事の本文とトークンを出さないこと", :json_log do
    ArticleContent.create!(article:, body: "秘密の本文" * 200)
    stub_llm(llm_error(429, "rate_limit_error"))

    lines = capture_json_log { described_class.call(edition_topic) }.to_json

    expect(lines).to include("429 rate_limit_error").and(exclude("秘密の本文")).and(exclude("test-token"))
  end
end
