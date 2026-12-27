class Article
  module Translation
    # 本文の HTML を、訳すブロックに分ける。中のタグは番号の印にして、LLM に HTML を書かせない。
    class SourceText
      INLINE = %w[a strong em del code sub sup kbd mark br].freeze
      # 訳さず、原文のものをそのまま使う。
      KEPT = %w[kbd code br].freeze
      # header は、ポストの発言者と日時。
      SKIPPED = "self::pre or self::header or self::p[@data-kind='embed']".freeze
      MARK = %r{<(/?)(\d+)(/?)>}

      # nodes は、訳文に置き換える連続したノード。elements は、印の番号ごとの元の要素。
      Block = Data.define(:number, :nodes, :text, :elements) do
        def tag
          nodes.first.parent.name.then { |name| name == "#document-fragment" ? "p" : name }
        end

        def plain_text
          nodes.map(&:text).join.squish
        end
      end

      attr_reader :fragment, :blocks

      def initialize(html)
        @fragment = Nokogiri::HTML5.fragment(html.to_s)
        @blocks = runs(@fragment).select { |nodes| translated?(nodes) }
                                 .map.with_index(1) { |nodes, number| block(nodes, number) }
      end

      private

      def runs(parent)
        parent.children.chunk_while { |left, right| inline?(left) && inline?(right) }.flat_map do |nodes|
          next [nodes] if inline?(nodes.first)

          nodes.first.element? && !nodes.first.at_xpath("self::*[#{SKIPPED}]") ? runs(nodes.first) : []
        end
      end

      def inline?(node)
        node.text? || (INLINE.include?(node.name) && node.element_children.all? { |child| inline?(child) })
      end

      # 原文に印と同じ文字があると、見分けられない。
      def translated?(nodes)
        nodes.map { |node| words(node) }.join.match?(/\p{L}/) && nodes.none? { |node| node.text.match?(MARK) }
      end

      def words(node)
        return node.text if node.text?

        KEPT.include?(node.name) ? "" : node.children.map { |child| words(child) }.join
      end

      def block(nodes, number)
        elements = {}
        Block.new(number:, nodes:, text: nodes.map { |node| marked(node, elements) }.join.strip, elements:)
      end

      def marked(node, elements)
        return node.text.gsub(/\s+/, " ") if node.text?

        number = elements.size + 1
        elements[number] = node
        return "<#{number}/>" if node.name == "br"

        inner = KEPT.include?(node.name) ? node.text.squish : node.children.map { |child| marked(child, elements) }.join
        "<#{number}>#{inner}</#{number}>"
      end
    end
  end
end
