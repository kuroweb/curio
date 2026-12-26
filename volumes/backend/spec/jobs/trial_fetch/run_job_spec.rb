RSpec.describe TrialFetch::RunJob do
  let(:trial_fetch) { TrialFetch.create!(url: "https://example.com/feed.xml") }

  before { freeze_time }

  it "相手サイトに早すぎれば、接続できる時刻を指定して登録し直すこと" do
    Site.create!(host: "example.com", next_available_at: 10.seconds.from_now)

    described_class.perform_now(trial_fetch.id)

    expect(SolidQueue::Job.sole).to have_attributes(scheduled_at: 10.seconds.from_now,
                                                    concurrency_key: "Site/example.com")
    expect(trial_fetch.reload.finished_at).to be_nil
  end

  it "相手サイトを長く待つなら、待ち時間を伝えて終えること" do
    Site.create!(host: "example.com", next_available_at: 1.hour.from_now)

    described_class.perform_now(trial_fetch.id)

    expect(trial_fetch.reload.error).to eq("相手サイトへの接続を控えています。約60分後に試してください")
  end

  it "終わった試し取得は、もう一度動いても取得しないこと" do
    trial_fetch.update!(finished_at: Time.current)

    described_class.perform_now(trial_fetch.id)

    expect(a_request(:any, /.*/)).not_to have_been_made
  end
end
