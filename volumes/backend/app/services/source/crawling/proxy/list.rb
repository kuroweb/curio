class Source
  module Crawling
    class Proxy
      # 接続情報を DB に置かないよう、プロセスのメモリに持つ。
      class List
        include Singleton

        TTL = 1.day
        RELOAD_INTERVAL = 5.minutes
        FETCH_TIMEOUT = 4

        def initialize
          @mutex = Mutex.new
          @endpoints = []
          @expires_at = nil
        end

        def sample(count)
          endpoints = @mutex.synchronize do
            reload if @endpoints.empty? || @expires_at.past?
            @endpoints
          end
          endpoints.sample(count)
        end

        # 認証情報が替わっていても、1日待たずに直るようにする。
        def expire_soon
          @mutex.synchronize { @expires_at = [@expires_at, RELOAD_INTERVAL.from_now].compact.min }
        end

        private

        def reload
          @endpoints = fetch
          @expires_at = TTL.from_now
        rescue ProxyError => e
          raise if @endpoints.empty?

          Rails.logger.warn("#{e.message}。前回の一覧を使い続けます")
          @expires_at = RELOAD_INTERVAL.from_now
        end

        def fetch
          url = ENV["DYNAMIC_PROXY_LIST_URL"].presence
          raise ProxyError, "プロキシが未設定です（DYNAMIC_PROXY_LIST_URL）" unless url

          response = download(url)
          raise ProxyError, "プロキシの一覧を取得できませんでした" unless response.is_a?(Net::HTTPSuccess)

          endpoints = response.body.lines.filter_map { |line| parse(line) }.uniq
          endpoints.presence || raise(ProxyError, "プロキシの一覧に、使えるプロキシがありません")
        end

        def download(url)
          uri = URI.parse(url)
          Timeout.timeout(FETCH_TIMEOUT) do
            Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == "https") { |http| http.request_get(uri.request_uri) }
          end
        rescue StandardError
          # 元の例外の文言には一覧の URL が入ることがある。
          raise ProxyError, "プロキシの一覧を取得できませんでした", cause: nil
        end

        def parse(line)
          host, port, username, password = line.strip.split(":", 4)
          return if [host, username, password].any?(&:blank?) || !port.to_i.between?(1, 65_535)

          Endpoint.new(host:, port: port.to_i, username:, password:)
        end
      end
    end
  end
end
