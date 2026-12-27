RSpec.describe Article::ReadingAid::RunJob do
  let(:article) { create_article }
  let(:aid) { article.reading_aids.create!(kind: "translation", source_digest: "a") }

  before do
    stub_llm_env
    allow(Article::ReadingAid::Runner).to receive(:call)
  end

  it "種類と記事が違っても、同時に1つだけ動かすこと" do
    keys = [1, 2].map { |id| described_class.new(id).concurrency_key }

    expect(keys.uniq.size).to eq(1)
    expect(described_class.concurrency_limit).to eq(1)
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
