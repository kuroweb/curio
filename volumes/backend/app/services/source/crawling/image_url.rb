class Source
  module Crawling
    # 相手サイトが示した画像の URL を、絶対 URL にする。使えない URL なら nil を返す。
    class ImageUrl
      # 画像の CDN には、題名などの指定を並べて、2,000文字を超える URL を示すものがある。
      MAX_LENGTH = 8000

      def self.call(...)
        new(...).call
      end

      def initialize(value, base:)
        @value = value.to_s.strip
        @base = base
      end

      def call
        return if @value.empty?

        uri = Addressable::URI.join(@base, @value)
        FeedUrl.call(valid?(uri.to_s) ? uri.to_s : uri.normalize.to_s, max_length: MAX_LENGTH)
      rescue ArgumentError, Addressable::URI::InvalidURIError
        nil
      end

      private

      # 署名付きの URL は、正規化で %3A が : に変わるだけでも拒否されるので、正しい URL は書き換えない。
      def valid?(url)
        URI.parse(url).present?
      rescue URI::InvalidURIError
        false
      end
    end
  end
end
