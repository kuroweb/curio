RSpec.describe Article::FieldDiscovery::RunJob do
  let(:tasks) { YAML.load_file(Rails.root.join("config/recurring.yml")).values }

  def times_of(job_class)
    day = Time.utc(2026, 1, 1, 15)
    schedules = tasks.select { |task| task["class"] == job_class.name }.pluck("schedule")
    schedules.flat_map { |schedule| Fugit.parse(schedule).within(day..(day + 1.day)).map(&:to_utc_time) }.sort
  end

  it "新しいタグを探すこと" do
    allow(Article::FieldDiscovery::Runner).to receive(:call)

    described_class.perform_now

    expect(Article::FieldDiscovery::Runner).to have_received(:call)
  end

  it "日本時間の21時45分に、その日の最後の要点が時間切れまで長引いても終わったあとに、1回だけ動くよう、予定を登録していること" do
    time = times_of(described_class).sole

    expect(time).to eq(Time.utc(2026, 1, 2, 12, 45))
    expect(times_of(Article::DigestBatch::ComposeJob).last + Llm::Client::TIMEOUT).to be < time
  end

  it "要点を書くジョブと同時に動かないこと" do
    expect(described_class.new).to have_attributes(concurrency_key: Article::DigestBatch::ComposeJob.new.concurrency_key,
                                                   concurrency_limit: 1)
  end
end
