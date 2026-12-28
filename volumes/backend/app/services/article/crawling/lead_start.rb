class Article
  module Crawling
    # 書き出しの前にある、本文の見出しと画像まで、本文の始まりをさかのぼる。
    class LeadStart
      CAPTION = /caption/i
      BUTTON_URL = %r{\A(?:#.*|javascript:.*)?\z|/(?:authors?|users?|profiles?)/}i

      def self.call(...)
        new(...).call
      end

      # main は、本文の大半が入った要素。なければ nil。
      def initialize(blocks, first, main:, titled:)
        @blocks = blocks
        @first = first
        @main = main
        @titled = titled
      end

      def call
        @first.downto(1).find { |index| !lead?(index - 1) } || 0
      end

      private

      def lead?(index)
        block = @blocks[index]
        return block.image? || block.heading_level if inside_main?(block) || body_heading?(block)

        lead_outside_main?(block, index)
      end

      def inside_main?(block)
        @main.nil? || block.node.ancestors.include?(@main)
      end

      # 本文とコメントが別の要素に分かれ、コメントのほうが長いページがある。
      def body_heading?(block)
        container = block.node.ancestors.find { |node| PageBody::CONTAINERS.include?(node.name) }
        block.heading_level && container && @blocks[@first].node.ancestors.include?(container)
      end

      # 本文の大半が入った要素より前の見出しは、題名のすぐ下の副題のほかは、横の欄や広告のもののことが多い。
      def lead_outside_main?(block, index)
        return !button?(block.node) if block.image?

        block.heading_level ? index.zero? && @titled : block.node["class"].to_s.match?(CAPTION)
      end

      # 共有のボタンと、著者のページへのリンクの写真。
      def button?(image)
        link = image.ancestors("a").first
        link.present? && link["href"].to_s.match?(BUTTON_URL)
      end
    end
  end
end
