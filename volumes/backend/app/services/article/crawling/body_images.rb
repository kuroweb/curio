class Article
  module Crawling
    # 本文の HTML の画像を、画面に出せるものだけにし、URL と説明を画像の要素にまとめる。
    class BodyImages
      # 遅れて読み込む画像は、src に仮の画像を置き、ほかの属性に URL を書く。
      URL_ATTRIBUTES = %w[data-src data-original data-lazy-src data-pagespeed-lazy-src src].freeze
      CAPTION = "data-caption".freeze
      # JavaScript が動かないときの画像。計測用の画像は、説明も大きさも書かないことが多い。
      FALLBACK = "img[alt]:not([alt='']), img[width]".freeze
      MIN_SIZE = 150
      # 投稿者の写真は、元の画像が大きくても、ページでは小さく出している。
      AVATAR = /avatar|rounded-full/i

      def self.call(...)
        new(...).call
      end

      def initialize(html, base:)
        @html = html
        @base = base
      end

      def call
        @html.css("noscript").each { |noscript| noscript.replace(noscript.css(FALLBACK)) }
        @html.css("img").each { |image| prepare(image) }
        @html.css("figcaption").each { |caption| add_caption(caption) }
      end

      private

      def prepare(image)
        url = URL_ATTRIBUTES.lazy.filter_map { |name| Source::Crawling::ImageUrl.call(image[name], base: @base) }.first
        return image.remove if url.nil? || small?(image) || avatar?(image, url)

        image["src"] = url
      end

      # アイコンと、計測用の画像を除く。片方だけが小さいものは、数行のコードや縦長の図のことがある。
      def small?(image)
        sizes = %w[width height].filter_map { |name| image[name].to_s[/\A\d+(?=(?:px)?\z)/]&.to_i }
        sizes.any? && sizes.max < MIN_SIZE
      end

      def avatar?(image, url)
        [image["class"], url].compact.any?(AVATAR)
      end

      def add_caption(caption)
        image = caption.ancestors("figure").first&.css("img")&.last
        image[CAPTION] ||= caption.text.squish if image
      end
    end
  end
end
