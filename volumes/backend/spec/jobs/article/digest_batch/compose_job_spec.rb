require "fugit"

RSpec.describe Article::DigestBatch::ComposeJob do
  it "要点を書くこと" do
    travel_to(Time.utc(2026, 1, 1, 21, 30))
    stub_llm_env
    Edition.create!(issued_on: Edition.today, status: :published)
    article = create_article
    ArticleContent.create!(article:, body: "本文")
    stub_llm(llm_result({ digests: [{ id: article.id, title: nil, summary: "記事の要点" }] }))

    described_class.perform_now

    expect(article.digest.summary).to eq("記事の要点")
  end

  it "日本時間の6時半から3時間おきに、1日の上限と同じ回数だけ動くよう、予定を登録していること" do
    tasks = YAML.load_file(Rails.root.join("config/recurring.yml"))
    schedule = Fugit.parse(tasks.fetch("compose_article_digests").fetch("schedule"))
    day = Time.utc(2026, 1, 1, 15)

    times = schedule.within(day..(day + 1.day)).map(&:to_utc_time)
    expect(times.first).to eq(Time.utc(2026, 1, 1, 21, 30))
    expect(times.size).to eq(Article::DigestBatch::Composer::DAILY_LIMIT)
  end
end
