RSpec.describe Article::Edition::Publisher do
  let(:source) { create_source }
  let(:edition) { Edition.create!(issued_on: Edition.today, status: :composing) }

  def selection(*articles, omitted_ids: [])
    Article::Edition::CandidateSelector::Selection.new(articles:, omitted_ids:)
  end

  def topic(*articles, section: "main")
    Article::Edition::Layout::Topic.new(section:, headline: "見出し", summary: "要約", reason: "理由",
                                        article_ids: articles.map(&:id))
  end

  it "話題、載せなかった記事、渡さなかった記事を残し、組み終えたことにすること" do
    articles = Array.new(4) { create_article(source) }

    described_class.call(edition, selection(*articles.first(3), omitted_ids: [articles[3].id]),
                         topics: [topic(articles[1], articles[0])])

    expect(edition.reload).to be_published
    expect(edition.topics.sole.articles).to eq([articles[1], articles[0]])
    expect(edition.edition_articles.where(edition_topic: nil).pluck(:article_id, :omitted))
      .to contain_exactly([articles[2].id, false], [articles[3].id, true])
  end

  it "代表の記事を、元のページの URL がある記事にすること" do
    without_url = create_article(source)
    without_url.entries.sole.update!(url: nil)
    openable = create_article(source)

    described_class.call(edition, selection(without_url.reload, openable), topics: [topic(without_url, openable)])

    expect(edition.topics.sole.articles).to eq([openable, without_url])
  end

  it "LLM を待つ間に消えた記事を除き、記事がなくなった話題を載せないこと" do
    other = create_source(url: "https://example.org/feed")
    removed = create_article(other)
    kept = create_article(source)
    candidates = selection(removed, kept)
    candidates.articles.each(&:url)
    Source::Remover.call(other)

    described_class.call(edition, candidates, topics: [topic(removed, section: "front"), topic(removed, kept)])

    expect(edition.topics.sole).to have_attributes(section: "main", position: 1, articles: [kept])
  end

  it "一面と主な話題だけ、深掘りのジョブを積むこと" do
    articles = Array.new(3) { create_article(source) }
    topics = %w[front main brief].zip(articles).map { |section, article| topic(article, section:) }

    described_class.call(edition, selection(*articles), topics:)

    jobs = SolidQueue::Job.where(class_name: "Article::DeepDive::ComposeJob", queue_name: "llm")
    expect(jobs.map { |job| job.arguments["arguments"] })
      .to match_array(edition.topics.where(section: %w[front main]).ids.zip)
  end

  it "組み終えた紙面を変えないこと" do
    described_class.call(edition, selection)

    expect { described_class.call(edition, selection(create_article(source))) }.not_to change(EditionArticle, :count)
  end

  it "置き換えるときは、その紙面の話題、候補、深掘りだけを消し、深掘りの呼び出しの記録は残すこと" do
    article = create_article(source)
    replaced = create_edition_topic(article)
    kept = create_edition_topic(article, issued_on: Edition.today + 1)
    [replaced, kept].each do |edition_topic|
      edition_topic.create_deep_dive!(what_happened: [], what_changes: [], who_is_affected: [], differences: [])
      edition_topic.create_llm_call!(purpose: :topic_deep_dive, model: "a", prompt_version: "a")
    end

    described_class.call(replaced.edition, selection(article), topics: [topic(article)], replace: true)

    expect(replaced.edition.topics.reload.sole.id).not_to eq(replaced.id)
    expect(replaced.edition.edition_articles.reload.sole.edition_topic).to eq(replaced.edition.topics.sole)
    expect(DeepDive.sole.edition_topic).to eq(kept)
    expect(kept.edition.edition_articles.sole.edition_topic).to eq(kept)
    expect(LlmCall.pluck(:edition_topic_id)).to contain_exactly(nil, kept.id)
  end

  it "置き換えた紙面の深掘りのジョブには、組み直した紙面の話題であることを渡すこと" do
    article = create_article(source)

    described_class.call(edition, selection(article), topics: [topic(article)], replace: true)

    arguments = SolidQueue::Job.sole.arguments["arguments"]
    expect(ActiveJob::Arguments.deserialize(arguments)).to eq([edition.topics.sole.id, { recomposed: true }])
  end
end
