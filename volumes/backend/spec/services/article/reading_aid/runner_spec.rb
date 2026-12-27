RSpec.describe Article::ReadingAid::Runner do
  let(:article) { create_article }
  let(:content) { ArticleContent.create!(article:, readable_body: "Hello") }

  before do
    travel_to(Time.zone.local(2026, 1, 2, 3))
    content
    stub_llm_env
    stub_llm(llm_text("[1] こんにちは"))
  end

  def create_aid(kind: "translation")
    article.reading_aids.create!(kind:, source_digest: ArticleReadingAid.digest_of(content.readable_body))
  end

  # ジョブと同じように、読み直してから動かす。
  def run(aid)
    described_class.call(ArticleReadingAid.find(aid.id))
    aid.reload
  end

  it "訳した本文と、呼び出しの記録を残すこと" do
    aid = run(create_aid)

    expect(aid).to have_attributes(status: "succeeded", content: { "body" => "こんにちは" }, failure: nil)
    expect(LlmCall.sole).to have_attributes(purpose: "article_translation", error: nil, output_tokens: 500,
                                            finished_at: Time.current)
  end

  it "詳しい要点を残すこと" do
    content.update!(readable_body: "a" * 500)
    stub_llm(llm_result(detailed_digest_output))

    aid = run(create_aid(kind: "detailed_digest"))

    expect(aid).to have_attributes(status: "succeeded",
                                   content: { "points" => %w[要点1 要点2 要点3], "novelty" => nil, "terms" => [] })
    expect(LlmCall.sole.purpose).to eq("article_detailed_digest")
  end

  it "LLM が失敗するか、出力を使えなければ、書いたものを残さず、理由を残すこと" do
    { llm_error(429, "rate_limit_error") => /429/, llm_text("訳せません") => "訳の行が原文と合いません" }.each do |result, message|
      ArticleReadingAid.delete_all
      stub_llm(result)

      expect(run(create_aid)).to have_attributes(status: "failed", content: nil, failure: message)
      expect(LlmCall.last.error).to match(message)
    end
  end

  it "想定外のエラーは、理由を残して伝えること" do
    aid = create_aid
    allow(Llm::Client).to receive(:new).and_raise(TypeError)

    expect { run(aid) }.to raise_error(TypeError)
    expect(aid.reload.failure).to include("想定外")
    expect(LlmCall.sole.error).to include("想定外")
  end

  it "順番を待つ間に本文が変わったら、いまの本文から書くこと" do
    aid = create_aid
    content.update!(readable_body: "Bye")
    stub_llm(llm_text("[1] さようなら"))

    expect(run(aid)).to be_written_from("Bye")
  end

  it "トークンがなければ、LLM を呼ばず、理由を残すこと" do
    stub_llm_env(token: "")

    expect(run(create_aid).failure).to eq("Claude のトークンが設定されていません")
    expect(claude_call_count).to eq(0)
  end

  it "順番を待つ間に、本文が日本語に変わるか、1日20回を使い切っていれば、LLM を呼ばず、理由を残すこと" do
    aid = create_aid
    20.times { LlmCall.create!(purpose: "article_translation", model: "a", prompt_version: "a") }
    expect(run(aid).failure).to include("1日20回まで")

    LlmCall.delete_all
    aid.update!(started_at: nil, finished_at: nil, error: nil)
    content.update!(readable_body: "こんにちは")
    expect(run(aid).failure).to eq("この記事には作れません")
    expect(claude_call_count).to eq(0)
  end

  it "2回動いても、1回しか呼ばないこと" do
    aid = create_aid

    2.times { run(aid) }

    expect(claude_call_count).to eq(1)
  end

  it "30分より長く順番を待ったら、始めないこと" do
    aid = create_aid
    travel_to(31.minutes.from_now)

    expect(run(aid).failure).to eq("途中で止まりました")
    expect(LlmCall.count).to eq(0)
  end
end
