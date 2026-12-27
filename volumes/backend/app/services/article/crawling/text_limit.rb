class Article
  module Crawling
    # タグと URL を数えずに、文字の数で本文を切る。
    class TextLimit
      def self.call(...)
        new(...).call
      end

      def initialize(html)
        @html = html
      end

      def call
        fragment = Nokogiri::HTML5.fragment(@html)
        rest = ArticleContent::MAX_READABLE_LENGTH
        last = fragment.xpath(".//text()").find do |node|
          rest -= node.text.length
          rest <= 0
        end
        cut(last, rest) if last
        fragment.to_html
      end

      private

      def cut(last, rest)
        last.content = last.text[0, last.text.length + rest]
        last.xpath("following::node()").each(&:unlink)
      end
    end
  end
end
