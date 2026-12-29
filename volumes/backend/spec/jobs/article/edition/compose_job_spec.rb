require "fugit"

RSpec.describe Article::Edition::ComposeJob do
  it "今日の紙面を組むこと" do
    travel_to(Time.utc(2026, 1, 1, 21))
    stub_llm_env
    article = create_article(create_source, published_at: 1.hour.ago)
    stub_llm(llm_result(edition_output(dropped: [article.id])))

    described_class.perform_now

    expect(Edition.sole).to be_published
  end

  it "日本時間の朝6時から組み始めるよう、予定を登録していること" do
    tasks = YAML.load_file(Rails.root.join("config/recurring.yml"))
    schedule = Fugit.parse(tasks.fetch("compose_edition").fetch("schedule"))

    expect(schedule.next_time(Time.utc(2026, 1, 1, 15)).to_utc_time).to eq(Time.utc(2026, 1, 1, 21))
  end
end
