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

  it "日本時間の5時台に2回と、6時半から21時半までの10分おきに、1日の上限と同じ回数だけ動くよう、予定を登録していること" do
    tasks = YAML.load_file(Rails.root.join("config/recurring.yml")).values
    schedules = tasks.select { |task| task["class"] == described_class.name }.pluck("schedule")
    day = Time.utc(2026, 1, 1, 15)

    times = schedules.flat_map { |schedule| Fugit.parse(schedule).within(day..(day + 1.day)).map(&:to_utc_time) }.sort
    before_edition = [[20, 20], [20, 45]].map { |time| Time.utc(2026, 1, 1, *time) }
    after_edition = Array.new(91) { |n| Time.utc(2026, 1, 1, 21, 30) + (n * 10).minutes }
    expect(after_edition.last).to eq(Time.utc(2026, 1, 2, 12, 30))
    expect(times).to eq(before_edition + after_edition)
    expect(times.size).to eq(Article::DigestBatch::Composer::DAILY_LIMIT)
  end

  it "LLM が時間切れになっても、朝の紙面を組む前に終わる時刻に予定していること" do
    tasks = YAML.load_file(Rails.root.join("config/recurring.yml"))
    schedule = Fugit.parse(tasks.fetch("compose_article_digests_before_edition").fetch("schedule"))
    opening_time = Edition.opening_time(Date.new(2026, 1, 2))

    last = schedule.previous_time(opening_time).to_utc_time
    expect(last + Llm::Client::TIMEOUT).to be < opening_time
  end
end
