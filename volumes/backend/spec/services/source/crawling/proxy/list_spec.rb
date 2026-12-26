RSpec.describe Source::Crawling::Proxy::List do
  let(:list) { described_class.send(:new) }
  let(:list_url) { "https://proxy-list.example/secret-token/list.txt" }
  let(:now) { Time.utc(2026, 1, 1) }

  before do
    stub_const("ENV", ENV.to_h.merge("DYNAMIC_PROXY_LIST_URL" => list_url))
    travel_to(now)
  end

  def usernames(count = 10)
    list.sample(count).map(&:username).sort
  end

  it "一覧を読み取り、1日の間は取り直さないこと" do
    request = stub_request(:get, list_url).to_return(body: "host1:8080:user:pa:ss\r\n\nhost2:8081:user2:pass2\n")

    expect(list.sample(10).sort_by(&:port).map { |endpoint| endpoint.to_h.values })
      .to eq([["host1", 8080, "user", "pa:ss"], ["host2", 8081, "user2", "pass2"]])
    travel_to(now + 23.hours)
    list.sample(1)
    expect(request).to have_been_requested.once
    travel_to(now + 25.hours)
    list.sample(1)
    expect(request).to have_been_requested.twice
  end

  it "アドレスとポートが同じ行も、認証情報が違えば別のものとして、重ならないように選ぶこと" do
    stub_request(:get, list_url).to_return(body: (1..30).map { |i| "host:80:user-#{i}:pass" }.join("\n"))

    expect(usernames(3).uniq.size).to eq(3)
  end

  it "形の違う行は使わないこと" do
    lines = %w[host:80:ok:pass :80:user:pass host:0:user:pass host:x:user:pass host:80 <html>]
    stub_request(:get, list_url).to_return(body: lines.join("\n"))

    expect(usernames).to eq(["ok"])
  end

  it "未設定なら失敗すること" do
    ["", nil].each do |value|
      stub_const("ENV", ENV.to_h.merge("DYNAMIC_PROXY_LIST_URL" => value))

      expect { list.sample(1) }.to raise_error(Source::Crawling::ProxyError, /未設定/)
    end
  end

  it "使えるプロキシがなければ失敗し、次は取り直すこと" do
    stub_request(:get, list_url).to_return({ body: "" }, { body: "host:80:ok:pass" })

    expect { list.sample(1) }.to raise_error(Source::Crawling::ProxyError, /使えるプロキシがありません/)
    expect(usernames).to eq(["ok"])
  end

  it "取得に失敗したら、一覧の URL を文言にも原因の例外にも含めずに失敗すること" do
    stub_request(:get, list_url).to_return({ status: 503 })
                                .then.to_raise(SocketError.new("secret-token")).then.to_timeout
    outcomes = Array.new(3) do
      list.sample(1)
    rescue Source::Crawling::ProxyError => e
      [e.message, e.cause]
    end
    stub_const("ENV", ENV.to_h.merge("DYNAMIC_PROXY_LIST_URL" => "https://secret-token/ 不正"))

    expect(outcomes).to all(eq(["プロキシの一覧を取得できませんでした", nil]))
    expect { list.sample(1) }.to raise_error(Source::Crawling::ProxyError, "プロキシの一覧を取得できませんでした")
  end

  it "期限が切れて取り直せなければ、前の一覧を使い続け、5分後にまた取り直すこと" do
    request = stub_request(:get, list_url)
              .to_return({ body: "host:80:old:pass" }, { status: 503 }, { body: "host:80:new:pass" })
    allow(Rails.logger).to receive(:warn)
    list.sample(1)

    travel_to(now + 25.hours)
    2.times { expect(usernames).to eq(["old"]) }
    expect(request).to have_been_requested.twice
    expect(Rails.logger).to have_received(:warn).once.with("プロキシの一覧を取得できませんでした。前回の一覧を使い続けます")
    travel_to(now + 25.hours + 6.minutes)
    expect(usernames).to eq(["new"])
  end

  it "どのプロキシも使えなかったら、1日待たずに5分後に取り直すこと" do
    stub_request(:get, list_url).to_return({ body: "host:80:old:pass" }, { body: "host:80:new:pass" })
    list.sample(1)

    list.expire_soon
    travel_to(now + 3.minutes)
    list.expire_soon

    expect(usernames).to eq(["old"])
    travel_to(now + 6.minutes)
    expect(usernames).to eq(["new"])
  end
end
