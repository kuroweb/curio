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
        fragment.css("img:not([width])").each do |image|
          image["width"], image["height"] = sizes[image["src"]] if sizes.key?(image["src"])
        end
        fragment.to_html
      end

      private

      def sizes
        @sizes ||= @article.images.measured.pluck(:url, :width, :height).to_h { |url, *size| [url, size.map(&:to_s)] }
      end
    end
  end
end
