class Article
  module BodyImage
    # 画像の先頭だけを読み、大きさを記録する。
    class Syncer
      # 形式と大きさは、先頭に書いてある。
      REQUEST = { accept: "image/webp, image/png, image/jpeg, image/gif", max_bytes: 64.kilobytes,
                  range: "bytes=0-65535" }.freeze
      TYPES = %i[webp png jpeg gif].freeze

      # 取り直しても変わらない。
      class UnknownSizeError < StandardError
      end

      def self.call(...)
        new(...).call
      end

      def initialize(image)
        @image = image
      end

      def call
        width, height = measure
        @image.update!(width:, height:, next_fetch_at: nil, last_error: nil)
      rescue UnknownSizeError, Source::Crawling::UnreadableError => e
        fail_with(e, next_fetch_at: nil)
      rescue Source::Crawling::ProxyError => e
        postpone(Source::Crawling::Syncer::PROXY_RETRY_INTERVAL.from_now, last_error: e.message)
      rescue Source::Crawling::Error => e
        fail_with(e)
      end

      # 相手サイトの失敗ではないので、試した回数に数えない。
      def postpone(time, **attributes)
        @image.update!(next_fetch_at: time, attempt_count: @image.attempt_count - 1, **attributes)
      end

      private

      # SVG は、書いてある大きさと、ブラウザが出す大きさが違うことがある。
      def measure
        body = Source::Crawling::Crawler.call(@image.url, **REQUEST).body
        image = FastImage.new(StringIO.new(body))
        raise UnknownSizeError, "画像の大きさを読み取れませんでした" unless TYPES.include?(image.type) && image.size&.all?(&:positive?)

        image.size
      end

      # 大きさが分からなくても画像は出るので、警告にしない。
      def fail_with(error, **attributes)
        @image.update!(last_error: error.message, **attributes)
        Rails.logger.info("本文の画像の大きさを調べられませんでした（article_id: #{@image.article_id}）: #{error.message}")
      end
    end
  end
end
