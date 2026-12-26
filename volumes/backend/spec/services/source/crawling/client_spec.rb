RSpec.describe Source::Crawling::Client do
  def call(url, time_limit: 2)
    described_class.call(url, headers: {}, time_limit:)
  end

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

      expect(Net::HTTP).to have_received(:start).once.with("mixed.example.com", 80, nil,
                                                           hash_including(ipaddr: "93.184.215.14"))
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

    it "少しずつ返し続ける応答を、全体の制限時間で打ち切ること" do
      stub_const("SsrfFilter::IPV4_BLACKLIST", [])
      thread = Thread.new do
        socket = server.accept
        socket.write("HTTP/1.1 200 OK\r\n\r\n")
        loop { socket.write("a") && sleep(0.1) }
      rescue SystemCallError
        nil
      end
      started_at = Process.clock_gettime(Process::CLOCK_MONOTONIC)

      expect { call("http://127.0.0.1:#{port}/", time_limit: 0.5) }.to raise_error(Source::Crawling::Error, /20秒以内/)
      expect(Process.clock_gettime(Process::CLOCK_MONOTONIC) - started_at).to be < 1.5
    ensure
      thread&.kill
    end
  end
end
