RSpec.describe Article::ReadingAid::RunJob do
  let(:article) { create_article }
  let(:aid) { article.reading_aids.create!(kind: "translation", source_digest: "a") }

  before do
    stub_llm_env
    allow(Article::ReadingAid::Runner).to receive(:call)
  end

  it "同時に1つだけ、並んでいるほかのジョブより先に動かすこと" do
    jobs = [described_class.new(1), described_class.new(2)]

    expect(jobs.map(&:concurrency_key).uniq.size).to eq(1)
    expect(jobs.map(&:concurrency_limit)).to all(eq(1))
    expect(jobs.first.priority).to be < Article::DigestBatch::ComposeJob.new.priority.to_i
  end

  it "朝6時を過ぎて、その日の紙面が決まっていなければ、1分後に積み直すこと" do
    travel_to(Edition.opening_time(Date.new(2026, 1, 2)))

    described_class.perform_now(aid.id)

    expect(Article::ReadingAid::Runner).not_to have_received(:call)
    expect(SolidQueue::Job.sole).to have_attributes(class_name: described_class.name, scheduled_at: 1.minute.from_now)
  end

  it "紙面が決まったあとと、朝6時より前は、すぐ動かすこと" do
    travel_to(Edition.opening_time(Date.new(2026, 1, 2)) - 1.second)
    described_class.perform_now(aid.id)
    travel_to(1.hour.from_now)
    Edition.create!(issued_on: Edition.today, status: :failed)
    described_class.perform_now(aid.id)

    expect(Article::ReadingAid::Runner).to have_received(:call).with(aid).twice
  end

  it "紙面の候補がない間は、すぐ動かすこと" do
    travel_to(Edition.opening_time(Date.new(2026, 1, 2)))
    Edition.create!(issued_on: Edition.today, status: :no_candidates)

    described_class.perform_now(aid.id)

    expect(Article::ReadingAid::Runner).to have_received(:call).with(aid)
  end

  it "30分より長く紙面を待ったら、積み直さないこと" do
    travel_to(Edition.opening_time(Date.new(2026, 1, 2)))
    aid
    travel_to(31.minutes.from_now)

    described_class.perform_now(aid.id)

    expect(SolidQueue::Job.count).to eq(0)
  end

  it "待つ間に消えていたら、何もせずに終えること" do
    expect { described_class.perform_now(0) }.not_to raise_error
  end
end
