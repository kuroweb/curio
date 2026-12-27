class Article
  module Crawling
    # 本文と判定したブロックの範囲を、手を加える前の HTML から切り出す。
    class BodyRange
      # 参考資料の一覧のように、リンクだけの項目は、本文と判定したブロックに入らない。
      BLOCKS = %w[h2 h3 h4 h5 h6 p ul ol dl hr blockquote pre table figure details].freeze

      def self.call(...)
        new(...).call
      end

      def initialize(nodes)
        @first = nodes.first
        @last = nodes.last
      end

      def call
        extend_last
        root = common_ancestor
        inside(@first, root).each { |node| node.xpath("preceding-sibling::node()").unlink }
        inside(@last, root).each { |node| node.xpath("following-sibling::node()").unlink }
        root
      end

      private

      def extend_last
        @last = @last.next_element while BLOCKS.include?(@last.next_element&.name)
      end

      def inside(node, root)
        [node, *node.ancestors.take_while { |ancestor| ancestor != root }]
      end

      # 1つのブロックだけの本文でも、そのブロックの要素を残す。
      def common_ancestor
        ancestors = @last.ancestors
        @first.ancestors.find { |node| ancestors.include?(node) }
      end
    end
  end
end
