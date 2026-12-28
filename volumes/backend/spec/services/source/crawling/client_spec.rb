RSpec.describe Source::Crawling::Client do
  def call(url, time_limit: 2, &)
    described_class.call(url, proxy: Source::Crawling::Proxy.new, headers: {}, time_limit:, &)
  end

  def error_of(url, **)
    call(url, **)
    nil
  rescue Source::Crawling::Error => e
    e
  end

  before { stub_proxies }

  describe "内部のネットワークへの接続" do
    {
      "ループバック" => "127.0.0.1", "自宅ネットワーク" => "192.168.1.1", "クラスタ内" => "10.96.0.1", "Docker" => "172.18.0.2",
      "リンクローカル" => "169.254.169.254", "Tailscale" => "100.64.0.1", "Tailscale の範囲の末尾" => "100.127.255.254",
      "未指定" => "0.0.0.0", "IPv6 のループバック" => "::1", "Tailscale の ULA" => "fd7a:115c:a1e0::1", "ULA" => "fc00::1",
      "IPv6 のリンクローカル" => "fe80::1", "IPv4 射影" => "::ffff:192.168.1.1", "NAT64" => "64:ff9b::c0a8:101"
    }.each do |label, address|
      it "#{label}（#{address}）に解決される名前を拒否すること" do
        stub_resolver("internal.example.com" => address)

        expect { call("http://internal.example.com/feed") }
          .to raise_error(Source::Crawling::Error, "内部のネットワークへの接続は許可していません")
        expect(a_request(:any, /.*/)).not_to have_been_made
      end
    end

    it "公開と内部の両方に解決される名前では、公開のアドレスにだけ接続すること" do
      stub_resolver("mixed.example.com" => ["10.0.0.1", "93.184.215.14"])
      stub_request(:get, "http://mixed.example.com/").to_return(body: "ok")
      allow(Net::HTTP).to receive(:start).and_call_original

      call("http://mixed.example.com/")

      expect(Net::HTTP).to have_received(:start).once.with(
        "mixed.example.com", 80, nil, hash_including(ipaddr: "93.184.215.14", proxy_address: "proxy.example")
      )
    end
  end

  # WebMock を外し、実際に待ち受けているサーバーへ接続が来ないことを確かめる。
  describe "実際のサーバー" do
    let(:server) { TCPServer.new("127.0.0.1", 0) }
    let(:port) { server.addr[1] }

    before { WebMock.allow_net_connect! }

    after do
      server.close
      WebMock.disable_net_connect!
    end

    %w[127.0.0.1 localhost [::ffff:127.0.0.1]].each do |host|
      it "#{host} で待ち受けているサーバーに接続しないこと" do
        expect { call("http://#{host}:#{port}/") }
          .to raise_error(Source::Crawling::Error, "内部のネットワークへの接続は許可していません")
        expect(server.accept_nonblock(exception: false)).to eq(:wait_readable)
      end
    end
  end

  # WebMock を外し、手元のプロキシに実際に接続して確かめる。
  describe "プロキシ" do
    let(:proxies) { [] }

    before do
      stub_resolver
      WebMock.allow_net_connect!
    end

    after do
      proxies.each(&:stop)
      WebMock.disable_net_connect!
    end

    def start_proxy(...)
      FakeProxy.new(...).tap { |proxy| proxies << proxy }
    end

    def stopped_proxy
      start_proxy.tap(&:stop)
    end

    # 相手サイトの代わりに、自分で署名した証明書で TLS に応じる。
    def accept_tls(socket)
      key = OpenSSL::PKey::EC.generate("prime256v1")
      context = OpenSSL::SSL::SSLContext.new
      context.add_certificate(self_signed_certificate(key), key)
      OpenSSL::SSL::SSLSocket.new(socket, context).accept
    end

    def self_signed_certificate(key)
      certificate = OpenSSL::X509::Certificate.new
      certificate.subject = certificate.issuer = OpenSSL::X509::Name.parse("/CN=example.com")
      certificate.not_before = 1.day.ago
      certificate.not_after = 1.day.from_now
      certificate.public_key = key
      certificate.sign(key, "SHA256")
    end

    it "先頭だけを求めたときは、相手サイトが全体を送り続けても、そこで接続を切ること" do
      closed = Queue.new
      proxy = start_proxy("HTTP/1.1 200 OK\r\nContent-Length: 100000000\r\n\r\n#{'a' * 1000}") do |socket|
        closed << socket.wait_readable(2)
      end
      stub_proxies(proxy.endpoint)

      response = described_class.call("http://example.com/a.png", proxy: Source::Crawling::Proxy.new,
                                                                  headers: { "Range" => "bytes=0-499" },
                                                                  time_limit: 2, max_bytes: 500)

      expect(response).to have_attributes(status: 200, headers: include("content-length" => "100000000"),
                                          body: start_with("a" * 500))
      expect(proxy.requests.sole).to include("Range: bytes=0-499\r\n")
      expect(closed.pop).to be_truthy
    end

    it "http の相手サイトへの要求を、認証情報を付けてプロキシへ送ること" do
      proxy = start_proxy
      stub_proxies(proxy.endpoint)

      expect(call("http://example.com/feed").body).to eq("ok")
      expect(proxy.requests.sole).to start_with("GET http://example.com/feed HTTP/1.1\r\n")
        .and include("Proxy-Authorization: Basic #{['proxy-user:proxy-pass'].pack('m0')}")
    end

    it "https の相手サイトには、調べたアドレスへの中継を頼み、証明書を検証すること" do
      proxy = start_proxy("HTTP/1.1 200 Connection established\r\n\r\n") { |socket| accept_tls(socket) }
      stub_proxies(proxy.endpoint)

      expect(error_of("https://example.com/feed"))
        .to have_attributes(class: Source::Crawling::Error, message: "安全な接続（TLS）を確立できませんでした")
      expect(proxy.requests.sole).to start_with("CONNECT 93.184.215.14:443 HTTP/1.1\r\nHost: example.com:443\r\n")
    end

    it "内部のアドレスに解決される名前は、プロキシへ送らないこと" do
      proxy = start_proxy
      stub_proxies(proxy.endpoint)
      stub_resolver("internal.example.com" => "192.168.1.1")

      expect { call("http://internal.example.com/") }.to raise_error(Source::Crawling::Error, /内部のネットワーク/)
      expect(proxy.requests).to be_empty
    end

    it "IPv4 と IPv6 の両方があれば、IPv4 への中継を頼むこと" do
      proxy = start_proxy("HTTP/1.1 502 Bad Gateway\r\n\r\n")
      stub_proxies(proxy.endpoint)
      stub_resolver("example.com" => ["2606:2800:220:1::1", "93.184.215.14"])

      error_of("https://example.com/")

      expect(proxy.requests.sole).to start_with("CONNECT 93.184.215.14:443 ")
    end

    it "公開のアドレスが IPv6 だけなら、プロキシへ送らずに相手サイトの失敗にすること" do
      proxy = start_proxy
      stub_proxies(proxy.endpoint)

      ["2606:2800:220:1::1", ["2606:2800:220:1::1", "192.168.1.1"]].each do |addresses|
        stub_resolver("example.com" => addresses)

        expect(error_of("https://example.com/"))
          .to have_attributes(class: Source::Crawling::Error, message: "IPv4 のアドレスがない相手サイトには接続できません")
      end
      expect(proxy.requests).to be_empty
    end

    it "つながらないプロキシは、合計3つまで別のものに替えること" do
      proxy = start_proxy
      stub_proxies(stopped_proxy.endpoint, stopped_proxy.endpoint, proxy.endpoint)

      expect(call("http://example.com/").body).to eq("ok")
    end

    it "3つともつながらなければ、4つ目も直接の接続も試さずに失敗し、一覧を早めに取り直させること" do
      unused = start_proxy
      list = stub_proxies(*Array.new(3) { stopped_proxy.endpoint }, unused.endpoint)
      allow(Net::HTTP).to receive(:start).and_call_original

      expect { call("http://example.com/") }.to raise_error(Source::Crawling::ProxyError, "プロキシに接続できませんでした")
      expect(Net::HTTP).to have_received(:start)
        .with("example.com", 80, nil, hash_including(proxy_address: "127.0.0.1")).exactly(3).times
      expect(Net::HTTP).to have_received(:start).exactly(3).times
      expect(unused.requests).to be_empty
      expect(list).to have_received(:expire_soon).once
    end

    it "アドレスとポートが同じでも、認証情報が違えば別のプロキシとして試すこと" do
      proxy = start_proxy("HTTP/1.1 407 Proxy Authentication Required\r\nContent-Length: 0\r\n\r\n")
      stub_proxies(*(1..3).map { |i| proxy.endpoint(username: "user-#{i}") })

      %w[http https].each do |scheme|
        proxy.requests.clear
        expect { call("#{scheme}://example.com/") }.to raise_error(Source::Crawling::ProxyError, "プロキシの認証に失敗しました")
        credentials = proxy.requests.map { |request| request[/Proxy-Authorization: Basic (\S+)/i, 1].unpack1("m") }
        expect(credentials).to eq(%w[user-1:proxy-pass user-2:proxy-pass user-3:proxy-pass])
      end
    end

    it "プロキシが中継を断ったら、プロキシの失敗にすること" do
      proxy = start_proxy("HTTP/1.1 402 Payment Required\r\n\r\n")
      stub_proxies(proxy.endpoint)

      expect { call("https://example.com/") }.to raise_error(Source::Crawling::ProxyError, "プロキシが中継を断りました（HTTP 402）")
    end

    it "プロキシから相手サイトにつながらないときは、相手サイトの失敗にして、別のプロキシで取り直さないこと" do
      proxy = start_proxy("HTTP/1.1 502 Bad Gateway\r\n\r\n")
      stub_proxies(proxy.endpoint, proxy.endpoint)

      expect(error_of("https://example.com/"))
        .to have_attributes(class: Source::Crawling::Error, message: "相手サイトに接続できませんでした（プロキシの応答: HTTP 502）")
      expect(proxy.requests.size).to eq(1)
    end

    [403, 429].each do |status|
      it "相手サイトが #{status} を返しても、別のプロキシで取り直さないこと" do
        proxy = start_proxy("HTTP/1.1 #{status} Error\r\nContent-Length: 0\r\n\r\n")
        stub_proxies(proxy.endpoint, proxy.endpoint)

        expect(call("http://example.com/").status).to eq(status)
        expect(proxy.requests.size).to eq(1)
      end
    end

    it "例外の文言、原因の例外、接続情報の表示に、プロキシのアドレスと認証情報を含めないこと" do
      rejecting = start_proxy("HTTP/1.1 407 127.0.0.1 proxy-user proxy-pass\r\nContent-Length: 0\r\n\r\n")
      broken = start_proxy("127.0.0.1 proxy-user proxy-pass\r\n\r\n")
      closing = start_proxy("")
      endpoints = [stopped_proxy, rejecting, broken, closing].map(&:endpoint)
      errors = endpoints.product(%w[http https]).map do |endpoint, scheme|
        stub_proxies(endpoint)
        error_of("#{scheme}://example.com/")
      end

      expect(errors).to all(have_attributes(class: be <= Source::Crawling::Error, cause: nil))
      texts = errors.map(&:detailed_message) + endpoints.flat_map { |endpoint| [endpoint.inspect, endpoint.to_s] }
      expect(texts.join).not_to match(/127\.0\.0\.1|#{endpoints.map(&:port).join('|')}|proxy-user|proxy-pass/)
    end

    it "プロキシが応答に足したヘッダーを返さないこと" do
      headers = ["ETag: v1", "Via: 1.1 a", "Proxy-Agent: a", "X-Cache: MISS from 127.0.0.1", "Content-Length: 0"]
      stub_proxies(start_proxy("HTTP/1.1 200 OK\r\n#{headers.join("\r\n")}\r\n\r\n").endpoint)

      expect(call("http://example.com/").headers).to eq("etag" => "v1", "content-length" => "0")
    end

    it "成功の応答のヘッダーをブロックに渡し、断られたら、本文を読み終えるのを待たずに終えること" do
      proxy = start_proxy("HTTP/1.1 200 OK\r\nContent-Type: application/pdf\r\n\r\n") do |socket|
        loop { socket.write("a") && sleep(0.1) }
      end
      stub_proxies(proxy.endpoint)

      expect { call("http://example.com/") { |headers| raise Source::Crawling::Error, headers["content-type"] } }
        .to raise_error(Source::Crawling::Error, "application/pdf")
    end

    it "エラーの応答は、ヘッダーをブロックに渡さずに返すこと" do
      stub_proxies(start_proxy("HTTP/1.1 403 Forbidden\r\nContent-Length: 0\r\n\r\n").endpoint)

      expect { |block| expect(call("http://example.com/", &block).status).to eq(403) }.not_to yield_control
    end

    it "少しずつ返し続ける応答を、全体の制限時間で打ち切ること" do
      proxy = start_proxy("HTTP/1.1 200 OK\r\n\r\n") { |socket| loop { socket.write("a") && sleep(0.1) } }
      stub_proxies(proxy.endpoint)
      started_at = Process.clock_gettime(Process::CLOCK_MONOTONIC)

      expect { call("http://example.com/", time_limit: 0.5) }.to raise_error(Source::Crawling::Error, /20秒以内/)
      expect(Process.clock_gettime(Process::CLOCK_MONOTONIC) - started_at).to be < 1.5
    end
  end
end
