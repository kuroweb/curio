class Source
  module Crawling
    class Client
      MAX_BYTES = 15.megabytes
      USER_AGENT = "curio".freeze
      ACCEPT = "application/rss+xml, application/atom+xml, application/xml;q=0.9, text/xml;q=0.9, */*;q=0.1".freeze
      ERROR_MESSAGES = {
        SsrfFilter::PrivateIPAddress => "内部のネットワークへの接続は許可していません",
        SsrfFilter::InvalidUriScheme => "http と https 以外の URL には接続できません",
        SsrfFilter::UnresolvedHostname => "ホスト名が見つかりません",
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

      def initialize(url, headers:, time_limit:)
        @url = url
        @headers = { "User-Agent" => USER_AGENT, "Accept" => ACCEPT }.merge(headers)
        @time_limit = time_limit
      end

      def call
        raise Error, ERROR_MESSAGES.fetch(Timeout::Error) unless @time_limit.positive?

        Timeout.timeout(@time_limit) { request }
      rescue *CONNECTION_ERRORS => e
        message = ERROR_MESSAGES.find { |error_class, _| e.is_a?(error_class) }&.last
        raise Error, message || "相手サイトに接続できませんでした（#{e.class}）"
      end

      private

      # リダイレクト先にも相手サイトごとの制限を通すため、ssrf_filter にはたどらせない。
      def request
        body = nil
        options = { headers: @headers, http_options:, max_redirects: 0, allow_unfollowed_redirects: true }
        response = SsrfFilter.get(@url, options) { |res| body = read_body(res) }
        Response.new(status: response.code.to_i, headers: response_headers(response), body:)
      end

      # Net::HTTP は失敗した GET を黙って送り直すので、止める。
      def http_options
        { open_timeout: @time_limit, read_timeout: @time_limit, max_retries: 0 }
      end

      def read_body(response)
        body = +"".b
        response.read_body do |chunk|
          body << chunk
          raise Error, "応答が上限の15MBを超えました" if body.bytesize > MAX_BYTES
        end
        body
      end

      def response_headers(response)
        response.to_hash.except("set-cookie").transform_values { |values| values.join(", ").force_encoding(Encoding::UTF_8).scrub }
      end
    end
  end
end
