class Article
  module Crawling
    # 本文の HTML を、見出し、段落、箇条書き、コード、表、画像に、並びの順のまま分ける。
    class BodyBlocks
      HEADINGS = %w[h1 h2 h3 h4 h5 h6].freeze
      ITEMS = %w[li dt dd].freeze
      # 項目の中にあっても、別に取り出す。
      SEPARATED = [*ITEMS, "pre", "table"].freeze
      # th がない表と、段落などが入った表は、レイアウトに使われている。
      DATA_TABLE = "self::table[.//th and not(.//p or .//li or .//pre or .//table)]".freeze
      MAX_LINK_RATIO = 0.7

      Block = Data.define(:node, :text) do
        def heading_level
          HEADINGS.index(node.name)
        end

        def image?
          node.name == "img"
        end

        # 投稿者や日付だけの段落と、URL だけの段落と、画像は、LLM に渡さない。
        def material?
          !image? && (node.name != "p" || PageParser.paragraph(node).present?)
        end
      end

      def self.call(...)
        new(...).call
      end

      # リンクで包まれた文章と、ほとんどがリンクの項目は、記事のページでは目次や別の記事への案内である。
      def initialize(parents)
        @parents = parents
      end

      # 同じページで繰り返す画像は、投稿者の写真や飾りのことが多い。
      def call
        @parents.flat_map { |parent| blocks(parent) }
                .uniq { |block| block.image? ? block.node["src"] : block.node.pointer_id }
      end

      private

      def blocks(parent, in_item: false)
        parent.element_children.flat_map do |node|
          next images(node) if node.name == "img" || skipped?(node, in_item)

          text = block_text(node)
          nested = nested?(node) ? blocks(node, in_item: in_item || ITEMS.include?(node.name)) : images(node)
          text ? [Block.new(node:, text:), *nested] : nested
        end
      end

      # 文章と一緒にリンクで包まれた画像は、別の記事への案内に付いている。
      def images(node)
        return [] if %w[pre table].include?(node.name)

        node.xpath("descendant-or-self::img[not(ancestor::a[normalize-space()])]")
            .map { |image| Block.new(node: image, text: image["alt"].to_s.squish) }
      end

      # 項目の中の見出しと段落は、項目の文に入っている。
      def skipped?(node, in_item)
        (node.name == "a" && node["href"]) || (in_item && [*HEADINGS, "p"].include?(node.name))
      end

      def nested?(node)
        wrapper?(node) || ([*HEADINGS, "p", "pre"].exclude?(node.name) && !node.at_xpath(DATA_TABLE))
      end

      # 段落を見出しのタグで包むページがある。
      def wrapper?(node)
        HEADINGS.include?(node.name) && node.at_css("p, ul, ol, pre, table").present?
      end

      def block_text(node)
        return if wrapper?(node)

        case node.name
        when *HEADINGS, "p" then node.text.squish.presence
        when *ITEMS then item(node)
        when "pre" then node.text.strip.then { |text| text if text.match?(/[^\d\s]/) }
        when "table" then table(node)
        end
      end

      def item(node)
        texts = item_texts(node)
        text = texts.map(&:text).join.squish
        return if text.empty?

        linked = texts.select { |part| part.at_xpath("ancestor::a[@href]") }.map(&:text).join.squish
        text if linked.length <= text.length * MAX_LINK_RATIO
      end

      def item_texts(node)
        node.children.flat_map do |child|
          next [] if SEPARATED.include?(child.name)

          child.text? ? [child] : item_texts(child)
        end
      end

      def table(node)
        return unless node.at_xpath(DATA_TABLE)

        node.css("tr").map { |row| row.css("th, td").map { |cell| cell.text.squish }.join(" | ") }.join("\n").presence
      end
    end
  end
end
