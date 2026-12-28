class Source
  module Crawling
    class Crawler
      TIME_LIMIT = 20
      MAX_REDIRECTS = 5
      REDIRECT_STATUSES = [301, 302, 303, 307, 308].freeze
      UNREADABLE_STATUSES = [401, 403, 404].freeze
      RETRY_LATER_STATUSES = [429, 503].freeze
      DEFAULT_RETRY_AFTER = 60.minutes

      # body が nil なら、前回から変わっていない。
      Document = Data.define(:url, :headers, :body) do
        def digest
          body && Digest::SHA256.hexdigest(body)
        end
      end

      def self.call(...)
        new(...).call
      end

      # range を渡すと、応答が max_bytes を超えても失敗とせず、そこで読むのをやめる。
      def initialize(url, etag: nil, last_modified: nil, accept: Client::ACCEPT, range: nil, # rubocop:disable Metrics/ParameterLists -- 要求のヘッダーと揃える
                     max_bytes: Client::MAX_BYTES, &check_headers)
        @url = url
        @validators = { "If-None-Match" => etag, "If-Modified-Since" => last_modified }.compact
        # 圧縮した応答は、途中までしか読まないと展開できない。
        @range = range ? { "Range" => range, "Accept-Encoding" => "identity" } : {}
        @accept = accept
        @max_bytes = max_bytes
        @check_headers = check_headers
        @remaining_time = TIME_LIMIT
        @reservations = {}
        @proxy = Proxy.new
      end

      def call
        url = @url
        (MAX_REDIRECTS + 1).times do
          response = get(url)
          return Document.new(url:, headers: response.headers, body: document_body(response)) unless redirect?(response)

          url = redirect_url(url, response)
        end
        raise Error, "リダイレクトが上限の#{MAX_REDIRECTS}回を超えました"
      ensure
        @reservations.each_value(&:release)
      end

      private

      def get(url)
        host = Site.host_of(url)
        @reservations[host] ||= Site::Reservation.acquire(host)
        started_at = monotonic_time
        response = request(url)
        @remaining_time -= monotonic_time - started_at
        reject_retry_later(response, @reservations[host])
        response
      end

      def request(url)
        headers = { "Accept" => @accept, **@validators, **@range }
        Client.call(url, proxy: @proxy, headers:, time_limit: @remaining_time, max_bytes: @max_bytes, &@check_headers)
      end

      def reject_retry_later(response, reservation)
        return unless RETRY_LATER_STATUSES.include?(response.status)

        retry_at = retry_after(response.headers["retry-after"])
        reservation.postpone(retry_at)
        raise Error.new("相手サイトが取得を控えるよう求めています（HTTP #{response.status}）", retry_at:)
      end

      def retry_after(value)
        wait = value&.match?(/\A\d+\z/) ? value.to_i : Time.httpdate(value.to_s) - Time.current
        wait.clamp(0, Interval::MAX_AFTER_FAILURES.to_i).seconds.from_now
      rescue ArgumentError
        DEFAULT_RETRY_AFTER.from_now
      end

      def redirect?(response)
        REDIRECT_STATUSES.include?(response.status) && response.headers["location"].present?
      end

      def redirect_url(url, response)
        FeedUrl.call(URI.join(url, response.headers["location"]).to_s)
      rescue URI::Error, ArgumentError
        raise Error, "リダイレクト先の URL が正しくありません"
      end

      def document_body(response)
        return response.body if response.status.between?(200, 299)
        return if response.status == 304 && @validators.any?

        error_class = UNREADABLE_STATUSES.include?(response.status) ? UnreadableError : Error
        raise error_class, "相手サイトがエラーを返しました（HTTP #{response.status}）"
      end

      def monotonic_time
        Process.clock_gettime(Process::CLOCK_MONOTONIC)
      end
    end
  end
end
