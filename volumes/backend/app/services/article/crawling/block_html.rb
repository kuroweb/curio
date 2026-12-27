class Article
  module Crawling
    # 本文のブロックを、許可したタグと属性だけの HTML にする。
    # 1つの要素には、文字とブロックのどちらかだけを入れる。
    class BlockHtml
      RENDERERS = {
        **[*BodyBlocks::HEADINGS, "p"].index_with(:paragraph), **EmbedLink::ELEMENTS.index_with(:embed),
        "ul" => :list, "ol" => :list, "dl" => :definitions, "blockquote" => :quote, "pre" => :code, "hr" => :rule,
        "img" => :figure, "figure" => :figure, "table" => :table, "details" => :details
      }.freeze
      NAMES = [*RENDERERS.keys, "div", "section", "article", "main", "header", "footer", "aside", "center", "address",
               "li", "dt", "dd", "figcaption", "caption", "thead", "tbody", "tfoot", "tr", "th", "td", "summary"].freeze
      NOTE = /(?:\A|\s)(?:msg|alert|admonition|note|callout|tip|warning|markdown-alert)(?:\s|\z)/

      def self.call(...)
        new(...).call
      end

      def initialize(root, base:)
        @root = root
        @base = base
        @length = root.text.length
      end

      def call
        blocks(@root)
      end

      private

      # ブロックの間の文字は、段落か、包んでいた見出しにする。
      def blocks(parent, wrapper: "p")
        parent.children.chunk_while { |*nodes| nodes.all? { |node| inline?(node) } }.map do |nodes|
          inline?(nodes.first) ? paragraphs(nodes, wrapper) : block(nodes.first, wrapper)
        end.join
      end

      def inline?(node)
        return true unless node.element?
        return false if NAMES.include?(node.name)

        (node.name == "a" && node["href"] && node.text.present?) || node.css(*NAMES).empty?
      end

      def paragraphs(nodes, wrapper)
        inline(nodes).split(/(?:\s*<br>){2,}/).map { |html| element(wrapper, html) }.join
      end

      def block(node, wrapper)
        renderer = RENDERERS[node.name]
        renderer ? send(renderer, node) : container(node, wrapper)
      end

      # aside は、注意書きのほかに、目次、共有のボタン、著者の紹介にも使われる。
      def container(node, wrapper)
        return note(node) if note?(node)

        node.name == "aside" && node["role"] != "doc-footnote" ? "" : blocks(node, wrapper:)
      end

      def inline(nodes)
        InlineHtml.call(nodes, base: @base)
      end

      def paragraph(node)
        blocks(node, wrapper: node.name)
      end

      def rule(_node)
        "<hr>"
      end

      def code(node)
        CodeHtml.call(node)
      end

      def embed(node)
        EmbedLink.call(node, base: @base)
      end

      def definitions(node)
        element("dl", node.css("dt, dd").map { |item| element(item.name, content(item)) }.join)
      end

      def quote(node)
        PostHtml.call(node, base: @base) { |post| blocks(post) } || element("blockquote", blocks(node))
      end

      # ブロックがなければ、文字を段落で包まずに入れる。
      def content(node)
        node.children.all? { |child| inline?(child) } ? inline(node.children) : blocks(node)
      end

      def element(name, html, **attributes)
        return "" if html.blank?

        "<#{name}#{attributes.compact.map { |key, value| %( #{key}="#{ERB::Util.h(value)}") }.join}>#{html}</#{name}>"
      end

      def list(node)
        wrap_items(node)
        items = node.xpath("li").map { |item| element("li", content(item), value: number(item["value"])) }
        element(node.name, items.join, start: (number(node["start"]) if node.name == "ol"))
      end

      # 項目で包まずに、箇条書きの中に箇条書きを直接置くページがある。
      def wrap_items(node)
        node.element_children.each { |item| item.wrap("<li></li>") unless item.name == "li" }
      end

      def number(value)
        value.to_s[/\A\d{1,9}\z/]
      end

      def figure(node)
        FigureHtml.call(node, base: @base) { |inner| blocks(inner) }
      end

      def details(node)
        summary = node.at_css("summary")&.unlink
        html = blocks(node)
        return "" if html.empty?

        "<details>#{element('summary', summary ? inline(summary.children) : '')}#{html}</details>"
      end

      # 本文の全体を包む要素に、同じ名前の class を付けるサイトがある。
      def note?(node)
        node["class"].to_s.match?(NOTE) && node.text.length * 2 < @length
      end

      # 枠の先頭の「!」などの印は、画面で付ける。
      def note(node)
        element("aside", blocks(node).sub(%r{\A<p>[^\p{L}\p{N}<]+</p>}, ""))
      end

      # コードや表を中に入れた表は、レイアウトに使われている。
      def table(node)
        return blocks(node) if node.at_css("table, pre")

        TableHtml.call(node) { |cell| content(cell) }
      end
    end
  end
end
