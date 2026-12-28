class Source
  module Crawling
    class Client
      MAX_BYTES = 15.megabytes
      USER_AGENT = "curio".freeze
      ACCEPT = "application/rss+xml, application/atom+xml, application/xml;q=0.9, text/xml;q=0.9, */*;q=0.1".freeze
      # 相手サイトとの TLS の確立にも適用される。3つのプロキシを試しても、全体の制限時間に収まる長さにする。
      OPEN_TIMEOUT = 5
      PROXY_AUTHENTICATION_REQUIRED = 407
      # プロキシには届いたが、その先の相手サイトにつながらなかったときの応答。
      GATEWAY_ERROR_STATUSES = [502, 504].freeze
      # Net::HTTP は、プロキシを通すとき、プロキシへの TCP 接続の失敗にだけこの文言を付ける。
      PROXY_CONNECTION_FAILURE = "Failed to open TCP connection".freeze
      PROXY_HEADERS = /\A(via|proxy-.+)\z/
      ERROR_MESSAGES = {
        SsrfFilter::PrivateIPAddress => "内部のネットワークへの接続は許可していません",
        SsrfFilter::InvalidUriScheme => "http と https 以外の URL には接続できません",
        SsrfFilter::UnresolvedHostname => "ホスト名が見つかりません",
        Net::OpenTimeout => "相手サイトとの接続を時間内に確立できませんでした",
        Timeout::Error => "制限時間の20秒以内に取得できませんでした",
        OpenSSL::SSL::SSLError => "安全な接続（TLS）を確立できませんでした"
      }.freeze
      CONNECTION_ERRORS = [
        SsrfFilter::Error, SystemCallError, SocketError, IOError, OpenSSL::SSL::SSLError, Timeout::Error,
        Net::ProtocolError, Net::HTTPBadResponse, Net::HTTPHeaderSyntaxError, Zlib::Error,
        URI::InvalidURIError, IPAddr::Error
      ].freeze

      Response = Data.define(:status, :headers, :body)

      def self.call(...)
        new(...).call
      end

      # ブロックには、成功の応答のヘッダーを、本文を読む前に渡す。ブロックで例外を投げると、本文を読まずに終える。
      def initialize(url, proxy:, headers:, time_limit:, max_bytes: MAX_BYTES, &check_headers)
        @url = url
        @proxy = proxy
        @headers = { "User-Agent" => USER_AGENT, "Accept" => ACCEPT }.merge(headers)
        @time_limit = time_limit
        @max_bytes = max_bytes
        @check_headers = check_headers
      end

      def call
        raise Error, ERROR_MESSAGES.fetch(Timeout::Error) unless @time_limit.positive?

        Timeout.timeout(@time_limit) { @proxy.connect { |endpoint| request_through(endpoint) } }
      rescue *CONNECTION_ERRORS => e
        message = ERROR_MESSAGES.find { |error_class, _| e.is_a?(error_class) }&.last
        # 元の例外の文言にはプロキシのアドレスが入ることがあるので、cause に残さない。
        raise Error, message || "相手サイトに接続できませんでした（#{e.class}）", cause: nil
      end

      private

      def request_through(endpoint)
        request(endpoint)
      rescue Net::HTTPExceptions => e
        reject_tunnel(e.response.code.to_i)
      rescue SocketError, SystemCallError, Net::OpenTimeout => e
        raise unless e.message.start_with?(PROXY_CONNECTION_FAILURE)

        raise ProxyError, "プロキシに接続できませんでした", cause: nil
      end

      # Net::HTTPExceptions は、https の相手サイトへの中継（CONNECT）をプロキシが断ったときにだけ起きる。
      def reject_tunnel(status)
        reject_authentication if status == PROXY_AUTHENTICATION_REQUIRED
        raise ProxyError, "プロキシが中継を断りました（HTTP #{status}）", cause: nil unless GATEWAY_ERROR_STATUSES.include?(status)

        raise Error, "相手サイトに接続できませんでした（プロキシの応答: HTTP #{status}）", cause: nil
      end

      def reject_authentication
        raise ProxyError, "プロキシの認証に失敗しました", cause: nil
      end

      # リダイレクト先にも相手サイトごとの制限を通すため、ssrf_filter にはたどらせない。
      def request(endpoint)
        body = +"".b
        response = get(endpoint) do |res|
          @check_headers&.call(response_headers(res, endpoint)) if res.is_a?(Net::HTTPSuccess)
          read_body(res, body)
        end
        status = response.code.to_i
        reject_authentication if status == PROXY_AUTHENTICATION_REQUIRED && URI(@url).scheme == "http"

        Response.new(status:, headers: response_headers(response, endpoint), body:)
      end

      # read_body は、throw で読むのをやめる。ブロックを普通に終えると、Net::HTTP は残りの本文も読む。
      def get(endpoint, &)
        options = { headers: @headers, http_options: http_options(endpoint), resolver: method(:resolve),
                    max_redirects: 0, allow_unfollowed_redirects: true }
        catch(:read_enough) { SsrfFilter.get(@url, options, &) }
      end

      # Net::HTTP は失敗した GET を黙って送り直すので、止める。
      def http_options(endpoint)
        { open_timeout: [OPEN_TIMEOUT, @time_limit].min, read_timeout: @time_limit, max_retries: 0,
          **endpoint.http_options }
      end

      # ssrf_filter はアドレスの数だけ同じプロキシにつなぎ直すので、1つに絞る。内部のアドレスは ssrf_filter が拒否する。
      # Net::HTTP は CONNECT に IPv6 のアドレスを正しく書けないので、IPv4 だけを使う。
      def resolve(host)
        addresses = SsrfFilter::DEFAULT_RESOLVER.call(host)
        public_addresses = addresses.reject { |address| internal?(address) }
        return addresses if public_addresses.empty?

        address = public_addresses.select(&:ipv4?).sample
        raise Error, "IPv4 のアドレスがない相手サイトには接続できません" unless address

        [address]
      end

      def internal?(address)
        ranges = address.ipv4? ? SsrfFilter::IPV4_BLACKLIST : SsrfFilter::IPV6_BLACKLIST
        ranges.any? { |range| range.include?(address) }
      end

      def read_body(response, body)
        response.read_body do |chunk|
          body << chunk
          # 先頭だけを求めても、全体を返すサイトがある。
          throw :read_enough, response if @headers.key?("Range") && body.bytesize >= @max_bytes
          raise Error, "応答が上限の#{@max_bytes / 1.megabyte}MBを超えました" if body.bytesize > @max_bytes
        end
      end

      # http の相手サイトの応答には、プロキシが自分の名前を足すことがある。
      def response_headers(response, endpoint)
        headers = response.to_hash.except("set-cookie")
                          .transform_values { |values| values.join(", ").force_encoding(Encoding::UTF_8).scrub }
        headers.reject { |name, value| name.match?(PROXY_HEADERS) || value.include?(endpoint.host) }
      end
    end
  end
end
