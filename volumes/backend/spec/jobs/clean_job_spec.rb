RSpec.describe "期限の過ぎた記録を消すジョブ" do # rubocop:disable RSpec/DescribeClass
  before { freeze_time }

  it "FetchResult::CleanJob は、90日を過ぎた取得結果だけを消すこと" do
    source = create_source
    old, kept = [91, 89].map do |days|
      source.fetch_results.create!(url: source.url, body: "a", content_digest: days.to_s, fetched_at: days.days.ago)
    end

    2.times { FetchResult::CleanJob.perform_now }

    expect(FetchResult.where(id: [old, kept])).to eq([kept])
  end

  it "TrialFetch::CleanJob は、1日を過ぎた試し取得だけを消すこと" do
    TrialFetch.create!(url: "https://example.com", created_at: 25.hours.ago)
    kept = TrialFetch.create!(url: "https://example.com", created_at: 23.hours.ago)

    TrialFetch::CleanJob.perform_now

    expect(TrialFetch.all).to eq([kept])
  end
end
