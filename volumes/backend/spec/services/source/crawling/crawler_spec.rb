RSpec.describe Source::Crawling::Crawler do
  let(:url) { "https://example.com/feed.xml" }
  let(:now) { Time.utc(2026, 1, 1) }

  before do
    stub_resolver
    stub_proxies
    travel_to(now)
  end

  it "応答の本文とヘッダーを返し、User-Agent にはサービス名だけを入れること" do
    request = stub_request(:get, url).with(headers: { "User-Agent" => "curio" })
                                     .to_return(body: "本文", headers: { "ETag" => '"v1"', "Set-Cookie" => "a=b" })

    document = described_class.call(url)

    expect(request).to have_been_requested.once
    expect(document.body.force_encoding("UTF-8")).to eq("本文")
    expect(document.headers).to eq("etag" => '"v1"')
  end

  it "ETag と Last-Modified を送り、304 なら本文を nil にすること" do
    stub_request(:get,
                 url).with(headers: { "If-None-Match" => '"v1"',
                                      "If-Modified-Since" => "Thu, 01 Jan 2026 00:00:00 GMT" })
      .to_return(status: 304)

    document = described_class.call(url, etag: '"v1"', last_modified: "Thu, 01 Jan 2026 00:00:00 GMT")

    expect(document.body).to be_nil
  end

  describe "リダイレクト" do
    it "5回までたどり、最後の URL を返すこと" do
      5.times { |i| stub_request(:get, "https://example.com/#{i}").to_return(status: 302, headers: { "Location" => (i + 1).to_s }) }
      stub_request(:get, "https://example.com/5").to_return(body: "ok")

      expect(described_class.call("https://example.com/0").url).to eq("https://example.com/5")
    end

    it "6回目はたどらずに失敗すること" do
      6.times { |i| stub_request(:get, "https://example.com/#{i}").to_return(status: 302, headers: { "Location" => "/#{i + 1}" }) }

      expect { described_class.call("https://example.com/0") }.to raise_error(Source::Crawling::Error, /リダイレクトが上限の5回/)
      expect(a_request(:get, "https://example.com/6")).not_to have_been_made
    end

    it "別の相手サイトへのリダイレクトにも、その相手サイトの制限を通すこと" do
      Site::Reservation.acquire("example.org")
      stub_request(:get, url).to_return(status: 301, headers: { "Location" => "https://example.org/feed" })

      expect { described_class.call(url) }.to raise_error(Site::Reservation::UnavailableError)
      expect(a_request(:get, "https://example.org/feed")).not_to have_been_made
    end

    it "リダイレクト先が内部のアドレスなら接続しないこと" do
      stub_resolver("internal.example.com" => "192.168.0.10")
      stub_request(:get, url).to_return(status: 302, headers: { "Location" => "http://internal.example.com/" })

      expect { described_class.call(url) }.to raise_error(Source::Crawling::Error, "内部のネットワークへの接続は許可していません")
      expect(a_request(:get, "http://internal.example.com/")).not_to have_been_made
    end

    it "http と https 以外へのリダイレクトはたどらないこと" do
      stub_request(:get, url).to_return(status: 302, headers: { "Location" => "file:///etc/passwd" })

      expect { described_class.call(url) }.to raise_error(Source::Crawling::Error, "リダイレクト先の URL が正しくありません")
    end
  end

  it "どの要求にも同じプロキシを使い、リダイレクト先でも選び直さないこと" do
    list = stub_proxies
    stub_request(:get, url).to_return(status: 302, headers: { "Location" => "https://example.org/feed" })
    stub_request(:get, "https://example.org/feed").to_return(body: "ok")
    allow(Net::HTTP).to receive(:start).and_call_original

    described_class.call(url)

    expect(Net::HTTP).to have_received(:start).twice
    expect(Net::HTTP).to have_received(:start)
      .with(anything, 443, nil, hash_including(proxy_address: "proxy.example")).twice
    expect(list).to have_received(:sample).once
  end

  describe "429 と 503" do
    def retry_at
      described_class.call(url)
    rescue Source::Crawling::Error => e
      e.retry_at
    end

    it "Retry-After の秒数に従い、相手サイト全体の次の接続も延ばすこと" do
      stub_request(:get, url).to_return(status: 429, headers: { "Retry-After" => "7200" })

      expect(retry_at).to eq(now + 2.hours)
      expect(Site.find_by(host: "example.com").next_available_at).to eq(now + 2.hours)
    end

    it "Retry-After の日時に従うこと" do
      stub_request(:get, url).to_return(status: 503, headers: { "Retry-After" => "Thu, 01 Jan 2026 03:00:00 GMT" })

      expect(retry_at).to eq(now + 3.hours)
    end

    it "Retry-After がないか読み取れなければ、60分空けること" do
      stub_request(:get, url).to_return({ status: 429 }, { status: 503, headers: { "Retry-After" => "later" } })

      expect(retry_at).to eq(now + 60.minutes)
      open_sites
      expect(retry_at).to eq(now + 60.minutes)
    end

    it "長すぎる Retry-After は7日で打ち切ること" do
      stub_request(:get, url).to_return(status: 429, headers: { "Retry-After" => "99999999999" })

      expect(retry_at).to eq(now + 7.days)
    end
  end

  it "404 は理由を付けて失敗し、相手サイトを解放すること" do
    stub_request(:get, url).to_return(status: 404)

    expect { described_class.call(url) }.to raise_error(Source::Crawling::Error, /HTTP 404/)
    expect(Site.find_by(host: "example.com")).to have_attributes(leased_until: nil, next_available_at: now + 10.seconds)
  end

  it "15MB を超える応答は失敗すること" do
    stub_request(:get, url).to_return(body: "a" * (15.megabytes + 1))

    expect { described_class.call(url) }.to raise_error(Source::Crawling::Error, /15MB/)
  end

  it "時間切れと接続の失敗は、理由を付けて失敗すること" do
    stub_request(:get, url).to_timeout.then.to_raise(Errno::ECONNRESET)

    expect { described_class.call(url) }.to raise_error(Source::Crawling::Error, /時間内に確立できません/)
    open_sites
    expect { described_class.call(url) }.to raise_error(Source::Crawling::Error, /接続できませんでした/)
  end
end
