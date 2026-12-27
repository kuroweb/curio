RSpec.describe Article::DeepDive::ComposeJob do
  it "話題の深掘りを書くこと" do
    article = create_article(create_source)
    ArticleContent.create!(article:, body: "あ" * 1000)
    edition_topic = create_edition_topic(article)
    stub_llm_env
    stub_llm(llm_result(deep_dive_output(what_happened: [deep_dive_paragraph(article.id)])))

    described_class.perform_now(edition_topic.id)

    expect(edition_topic.reload.deep_dive).to be_present
  end

  it "話題が紙面の組み直しで消えていたら、何もせずに終えること" do
    expect { described_class.perform_now(0) }.not_to change(LlmCall, :count)
  end

  it "同時に1つだけ動かすこと" do
    keys = [1, 2].map { |id| described_class.new(id).concurrency_key }

    expect(keys.uniq.size).to eq(1)
    expect(described_class.concurrency_limit).to eq(1)
  end
end
