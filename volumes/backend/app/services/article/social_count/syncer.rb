class Article
  module SocialCount
    # 記事1件の数を API から取り、記録する。
    class Syncer
      # どちらの API の応答にも、記事の本文が入る。
      REQUEST = { accept: "application/json", max_bytes: 5.megabytes }.freeze
      # Qiita の API は、IP アドレスごとに1時間60回までで、残りの回数と、回数が戻る時刻をヘッダーで返す。
      MIN_RATE_REMAINING = 5
      RATE_PERIOD = 1.hour

      def self.call(...)
        new(...).call
      end

      def initialize(social_count)
        @social_count = social_count
        @endpoint = Endpoint::BY_KIND.fetch(social_count.kind)
      end

      # 取れなければ、前の数を残し、次の予定で取り直す。
      def call
        document = Source::Crawling::Crawler.call(@endpoint.url_for(@social_count.article), **REQUEST)
        wait_for_rate_reset(document.headers)
        @social_count.update!(count: read_count(document.body), counted_at: Time.current, last_error: nil)
      rescue Source::Crawling::ProxyError => e
        postpone(Source::Crawling::Syncer::PROXY_RETRY_INTERVAL.from_now, last_error: e.message)
      rescue Source::Crawling::Error => e
        fail_with(e)
      end

      def postpone(time, **attributes)
        @social_count.update!(next_fetch_at: time, **attributes)
      end

      private

      def read_count(body)
        count = JSON.parse(body.dup.force_encoding(Encoding::UTF_8).scrub).dig(*@endpoint.count_path)
        Number.call(count) || raise(TypeError)
      rescue JSON::ParserError, NoMethodError, TypeError
        raise Source::Crawling::Error, "応答から数を読み取れませんでした"
      end

      # 情報源と記事のページまで止めないよう、相手サイトではなく、数の予定だけを延ばす。
      def wait_for_rate_reset(headers)
        remaining, reset = headers.values_at("rate-remaining", "rate-reset")
        return if remaining.nil? || reset.nil? || remaining.to_i >= MIN_RATE_REMAINING

        reset_at = [Time.zone.at(reset.to_i), RATE_PERIOD.from_now].min
        ArticleSocialCount.where(kind: @social_count.kind, next_fetch_at: ...reset_at)
                          .update_all(next_fetch_at: reset_at, updated_at: Time.current) # rubocop:disable Rails/SkipsModelValidations -- 待つ予定をまとめて延ばす
      end

      # 相手サイトが断っただけの記事で警告が積もると、本当の異常が埋もれる。
      def fail_with(error)
        @social_count.update!(last_error: error.message)
        severity = error.is_a?(Source::Crawling::UnreadableError) ? Logger::INFO : Logger::WARN
        Rails.logger.add(severity, "記事の#{@social_count.kind}の数を取れませんでした" \
                                   "（article_id: #{@social_count.article_id}）: #{error.message}")
      end
    end
  end
end
