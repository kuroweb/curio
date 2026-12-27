class Source
  module Crawling
    # 応答にあった本文の HTML を、記事を読む画面に出すテキストにする。
    class FeedBody
      REMOVED = "script, style, template, noscript, form, button, figcaption".freeze
      BLOCKS = [*Article::Crawling::BodyBlocks::HEADINGS, *Article::Crawling::BodyBlocks::SEPARATED,
                "p", "div", "section", "article", "main", "header", "footer", "aside", "figure", "blockquote", "ul",
                "ol", "dl", "hr", "tbody", "thead", "tfoot", "tr", "td", "th", "center", "details", "summary"].freeze
      # 中の文字を、段落で包まずに読むもの。
      LEAVES = [*Article::Crawling::BodyBlocks::HEADINGS, *Article::Crawling::BodyBlocks::ITEMS, "p", "pre"].freeze

      def self.call(...)
        new(...).call
      end

      def initialize(html, base:)
        @html = html
        @base = base
      end

      def call
        fragment = Nokogiri::HTML5.fragment(@html.to_s.scrub.delete("\u0000"))
        Article::Crawling::BodyImages.call(fragment, base: @base)
        fragment.css(REMOVED).remove
        fragment.xpath(".//comment()").remove
        wrap_loose_texts(fragment)
        Article::Crawling::BodyBlocks.call([fragment], link_blocks: true).map(&:readable).join("\n").presence
      rescue ArgumentError
        # 入れ子が深すぎる HTML は Nokogiri が解析を断る。
        nil
      end

      private

      # 段落の要素を使わずに、文字と改行だけで書いた本文がある。
      def wrap_loose_texts(parent)
        parent.children.chunk_while { |*nodes| nodes.all? { |node| inline?(node) } }.each do |nodes|
          next wrap(nodes) if inline?(nodes.first)

          wrap_loose_texts(nodes.first) unless leaf?(nodes.first)
        end
      end

      def leaf?(node)
        LEAVES.include?(node.name) || node.at_xpath(Article::Crawling::BodyBlocks::DATA_TABLE)
      end

      def wrap(nodes)
        return if nodes.all? { |node| node.text.blank? }

        paragraph = nodes.first.document.create_element("p")
        nodes.first.add_previous_sibling(paragraph)
        nodes.each { |node| paragraph.add_child(node) }
      end

      def inline?(node)
        BLOCKS.exclude?(node.name) && node.css(*BLOCKS).empty?
      end
    end
  end
end
