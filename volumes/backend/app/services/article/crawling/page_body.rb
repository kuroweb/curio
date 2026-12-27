class Article
  module Crawling
    # 記事のページの本文を、ページの順のまま、LLM に渡すテキストにする。
    class PageBody
      # 長いコードや表が、上限までの本文を占めないようにする。
      MAX_BLOCK_LENGTH = 1000
      HEADINGS = %w[h1 h2 h3 h4 h5 h6].freeze
      ITEMS = %w[li dt dd].freeze
      # 項目の中にあっても、別に取り出す。
      SEPARATED = [*ITEMS, "pre", "table"].freeze
      CONTAINERS = %w[div section article main].freeze
      # th がない表と、段落などが入った表は、レイアウトに使われている。
      DATA_TABLE = "self::table[.//th and not(.//p or .//li or .//pre or .//table)]".freeze
      HEADED = "*[1][contains('#{HEADINGS.join(' ')}', name())]".freeze
      HEADED_DIV = "self::div[#{HEADED}]/following-sibling::div[1][#{HEADED}]".freeze
      MAX_LINK_RATIO = 0.7
      MIN_MAIN_RATIO = 0.75

      Block = Data.define(:node, :text) do
        delegate :length, to: :text

        def heading_level
          HEADINGS.index(node.name)
        end
      end

      def self.call(...)
        new(...).call
      end

      def initialize(bodies)
        @bodies = bodies
      end

      def call
        found = @bodies.flat_map { |body| blocks(body) }
        return if found.all?(&:heading_level)

        without_empty_headings(until_main_end(found)).map(&:text).join("\n")
      end

      private

      def blocks(parent, in_item: false)
        parent.element_children.reject { |node| skipped?(node, in_item) }.flat_map do |node|
          text = block_text(node)
          nested = nested?(node) ? blocks(node, in_item: in_item || ITEMS.include?(node.name)) : []
          text ? [Block.new(node:, text:), *nested] : nested
        end
      end

      # リンクの中の見出しと文章は、別の記事へのカード。項目の中の見出しと段落は、項目の文に入っている。
      def skipped?(node, in_item)
        (node.name == "a" && node["href"]) || (in_item && [*HEADINGS, "p"].include?(node.name))
      end

      def nested?(node)
        [*HEADINGS, "p", "pre"].exclude?(node.name) && !node.at_xpath(DATA_TABLE)
      end

      def block_text(node)
        case node.name
        when *HEADINGS then heading(node)
        when *ITEMS then item(node)
        when "p" then PageParser.paragraph(node)
        when "pre" then code(node)
        when "table" then table(node)
        end
      end

      def heading(node)
        text = node.text.squish
        "#{'#' * node.name[1].to_i} #{text}" if text.present?
      end

      # 目次や関連記事のように、ほとんどがリンクの項目は除く。
      def item(node)
        texts = item_texts(node)
        text = texts.map(&:text).join.squish
        linked = texts.select { |part| part.at_xpath("ancestor::a[@href]") }.map(&:text).join.squish
        "- #{text}" if text.present? && linked.length <= text.length * MAX_LINK_RATIO
      end

      def item_texts(node)
        node.children.flat_map do |child|
          next [] if SEPARATED.include?(child.name)

          child.text? ? [child] : item_texts(child)
        end
      end

      def code(node)
        text = node.text.strip
        "```\n#{text.truncate(MAX_BLOCK_LENGTH)}\n```" if text.match?(/[^\d\s]/)
      end

      def table(node)
        return unless node.at_xpath(DATA_TABLE)

        rows = node.css("tr").map { |row| row.css("th, td").map { |cell| cell.text.squish }.join(" | ") }
        rows.join("\n").truncate(MAX_BLOCK_LENGTH).presence
      end

      # 本文の大半が入った要素より後ろには、コメントや関連記事が並ぶ。前には、書き出しだけを分けたページがあるので残す。
      def until_main_end(blocks)
        main = main_node(blocks)
        main ? blocks[..(blocks.rindex { |block| block.node.ancestors.include?(main) })] : blocks
      end

      # ブロックを1つだけ包む要素は、長いコードや表の枠のことがあるので選ばない。
      def main_node(blocks)
        minimum = blocks.sum(&:length) * MIN_MAIN_RATIO
        large = blocks_by_container(blocks).select { |_, inside| inside.many? && inside.sum(&:length) >= minimum }
        large.keys.reject { |node| section?(node) }.max_by { |node| node.ancestors.size }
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
