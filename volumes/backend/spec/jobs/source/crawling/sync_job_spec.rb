RSpec.describe Source::Crawling::SyncJob do
  let(:source) { create_source(next_fetch_at: 1.hour.from_now, fetch_queued_at: Time.current) }

  before do
    freeze_time
    stub_resolver
    stub_proxies
  end

  it "情報源がないか休止中なら、取得しないこと" do
    source.update!(enabled: false)

    described_class.perform_now(source.id)

    expect(a_request(:any, /.*/)).not_to have_been_made
  end

  it "相手サイトに早すぎれば、接続できる時刻を指定して登録し直すこと" do
    Site.create!(host: "example.com", next_available_at: 10.seconds.from_now)

    described_class.perform_now(source.id)

    expect(SolidQueue::Job.sole.scheduled_at).to eq(10.seconds.from_now)
    expect(source.reload).to have_attributes(fetch_queued_at: 10.seconds.from_now, failure_count: 0)
    expect(a_request(:any, /.*/)).not_to have_been_made
  end

  it "相手サイトを長く待つなら、次回時刻をずらすこと" do
    Site.create!(host: "example.com", next_available_at: 2.hours.from_now)

    described_class.perform_now(source.id)

    expect(SolidQueue::Job.count).to eq(0)
    expect(source.reload).to have_attributes(next_fetch_at: 2.hours.from_now, fetch_queued_at: nil)
  end

  it "想定外のエラーでも理由を残し、ジョブは失敗させること" do
    stub_request(:get, source.url).to_return(body: rss(rss_item(1)))
    allow(Article::Writer).to receive(:call).and_raise("想定外")

    expect { described_class.perform_now(source.id) }.to raise_error("想定外")
    expect(source.reload).to have_attributes(failure_count: 1, last_error: "想定外のエラーで取得できませんでした", fetch_queued_at: nil)
  end

  it "取得している間に情報源が消されたら、何も残さずに終えること" do
    stub_request(:get, source.url).to_return do
      Source::Remover.call(Source.find(source.id))
      { body: rss(rss_item(1)) }
    end

    expect { described_class.perform_now(source.id) }.not_to raise_error
    expect([Source, Article, FetchResult, FetchHistory].map(&:count)).to all(eq(0))
  end

  it "順番を待つ間に情報源が消されたら、登録し直さないこと" do
    Site.create!(host: "example.com", next_available_at: 10.seconds.from_now)
    allow(Site::Reservation).to receive(:acquire).and_wrap_original do |acquire, host|
      Source::Remover.call(Source.find(source.id))
      acquire.call(host)
    end

    expect { described_class.perform_now(source.id) }.not_to raise_error
    expect(SolidQueue::Job.count).to eq(0)
  end
end
