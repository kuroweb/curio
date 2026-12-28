class Article
  module Crawling
    # 記事のページの本文を、LLM に渡すテキストと、画面に出す範囲の要素にする。
    class PageBody
      # 長いコードや表が、LLM に渡す上限までの本文を占めないようにする。
      MAX_BLOCK_LENGTH = 1000
      CONTAINERS = %w[div section article main].freeze
      HEADED = "*[1][contains('#{BodyBlocks::HEADINGS.join(' ')}', name())]".freeze
      HEADED_DIV = "self::div[#{HEADED}]/following-sibling::div[1][#{HEADED}]".freeze
      MIN_MAIN_RATIO = 0.75

      def self.call(...)
        new(...).call
      end

      def initialize(bodies, title: nil)
        @bodies = bodies
        @title = title.to_s
      end

      # 本文がなければ nil。
      def call
        blocks = until_main_end(without_title(BodyBlocks.call(@bodies)))
        return if blocks.select(&:material?).all?(&:heading_level)

        blocks = body_blocks(blocks)
        text = join([*@title_block, *blocks].select(&:material?)) { |block| material(block) }
        { text:, nodes: blocks.map(&:node) }
      end

      private

      # 題名は、画面で本文の外に出す。題名より前には、パンくずやカテゴリーが並ぶ。
      def without_title(blocks)
        lead = blocks.index { |block| block.material? && !block.heading_level } || blocks.size
        index = blocks.each_index.find { |i| title?(blocks[i], before_lead: i < lead) }
        return blocks unless index

        @title_block = blocks[index]
        blocks.drop(index + 1)
      end

      # 本文の「まとめ」のような見出しは、題名の一部と同じことがある。書き出しより後ろでは、題名の大半と同じものだけにする。
      def title?(block, before_lead:)
        block.node.name == "h1" && @title.include?(block.text) &&
          (before_lead || block.text.length * 2 >= @title.length)
      end

      def join(blocks, &)
        without_empty_headings(blocks).map(&).join("\n")
      end

      def material(block)
        case block.node.name
        when "p" then block.text
        when "pre" then "```\n#{block.text.truncate(MAX_BLOCK_LENGTH)}\n```"
        when "table" then block.text.truncate(MAX_BLOCK_LENGTH)
        when *BodyBlocks::ITEMS then "- #{block.text}"
        else "#{'#' * block.node.name[1].to_i} #{block.text}"
        end
      end

      def body_blocks(blocks)
        blocks[body_range(blocks)]
      end

      def body_range(blocks)
        inside = blocks.each_index.select { |index| blocks[index].material? && !blocks[index].heading_level }
        with_images(blocks, inside.first, inside.last)
      end

      # 書き出しと、その上の見出しのすぐ前の画像と、最後の段落のすぐ後ろの画像は、本文に入れる。
      def with_images(blocks, first, last)
        first = LeadStart.call(blocks, first, main: @main, titled: @title_block.present?)
        last += 1 while blocks[last + 1]&.image?
        first..last
      end

      # 本文の大半が入った要素より後ろには、コメントや関連記事が並ぶ。前には、書き出しだけを分けたページがあるので残す。
      def until_main_end(blocks)
        @main = main_node(blocks.select(&:material?))
        @main ? blocks[..(blocks.rindex { |block| block.node.ancestors.include?(@main) })] : blocks
      end

      # ブロックを1つだけ包む要素は、長いコードや表の枠のことがあるので選ばない。
      def main_node(blocks)
        minimum = length(blocks) * MIN_MAIN_RATIO
        large = blocks_by_container(blocks).select { |_, inside| inside.many? && length(inside) >= minimum }
        large.keys.reject { |node| section?(node) }.max_by { |node| node.ancestors.size }
      end

      # 別の記事の題名が並ぶ欄を、本文として数えない。
      def length(blocks)
        blocks.reject { |block| mostly_link?(block) }.sum { |block| material(block).length }
      end

      def mostly_link?(block)
        block.node.css("a[href]").sum { |link| link.text.squish.length } * 2 >= block.text.length
      end

      # 節ごとに包んだページの1つの節。本文の外の section は、レイアウトに使われている。
      def section?(node)
        inside = [node, *node.ancestors].take_while { |part| @bodies.exclude?(part) }
        inside.any? { |part| part.at_xpath("self::section/following-sibling::section") } || node.at_xpath(HEADED_DIV)
      end

      def blocks_by_container(blocks)
        blocks.each_with_object({}) do |block, containers|
          block.node.ancestors.each { |node| (containers[node] ||= []) << block if CONTAINERS.include?(node.name) }
        end
      end

      def without_empty_headings(blocks)
        blocks.reverse.each_with_object([]) do |block, kept|
          level = block.heading_level
          kept << block unless level && (kept.empty? || kept.last.heading_level&.<=(level))
        end.reverse
      end
    end
  end
end
