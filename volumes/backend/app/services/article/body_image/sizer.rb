class Article
  module BodyImage
    # 調べた大きさを、本文の HTML の画像に書き足す。保存した本文を変えると、日本語訳と詳しい要点が画面に出なくなる。
    class Sizer
      def self.call(...)
        new(...).call
      end

      def initialize(html, article:)
        @html = html
        @article = article
      end

      def call
        return @html if @html.nil? || sizes.empty?

        fragment = Nokogiri::HTML5.fragment(@html)
        fragment.css("img:not([width])").each { |image| apply(image, sizes[image["src"]]) if sizes.key?(image["src"]) }
        fragment.to_html
      end

      private

      # 小さい画像は、画面で読み込んだあとに消えて、下の本文が動くので、先に除く。
      def apply(image, size)
        return image.ancestors("figure").first&.remove if size.max < Crawling::BodyImages::MIN_SIZE

        image["width"], image["height"] = size.map(&:to_s)
      end

      def sizes
        @sizes ||= @article.images.measured.pluck(:url, :width, :height).to_h { |url, *size| [url, size] }
      end
    end
  end
end
