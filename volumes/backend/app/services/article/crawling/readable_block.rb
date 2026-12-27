class Article
  module Crawling
    # 1つのブロックを、記事を読む画面に出すテキストにする。コードと、説明のある画像のほかは、1行に1つ書く。
    class ReadableBlock
      # 壊れた HTML の大きな値で、表が際限なく広がるのを防ぐ。
      MAX_SPAN = 50
      # 見出し、箇条書き、表、コード、画像の印か、印ではないことを示す \ と見分けられない行の始まり。
      MARKUP_START = /\A(?:\#{1,6}\s|-\s|\d{1,4}\.\s|\||`{3,}\z|!\[|:\s|\\[-#\d|`\\!:])/
      # 段落の行頭には \ を付けるので、画像の行だけに当てはまる。
      IMAGE = /\A!\[/

      def self.call(...)
        new(...).call
      end

      def initialize(node, text)
        @node = node
        @text = text
      end

      def call
        case @node.name
        when "p" then paragraph
        when "pre" then code
        when "table" then table
        when "img" then image
        when *BodyBlocks::ITEMS then item
        else "#{'#' * @node.name[1].to_i} #{@text}"
        end
      end

      private

      def paragraph
        lines = @node.xpath(".//text() | .//br").slice_when { |_, node| node.name == "br" }
        lines.filter_map { |nodes| nodes.map(&:text).join.squish.presence }
             .map { |line| line.match?(MARKUP_START) ? "\\#{line}" : line }.join("\n")
      end

      def item
        depth = @node.ancestors.count { |parent| BodyBlocks::ITEMS.include?(parent.name) }
        "#{'  ' * depth}#{marker} #{@text}"
      end

      def marker
        return "-" unless @node.name == "li" && @node.parent.name == "ol"

        "#{(@node.parent['start'] || 1).to_i + @node.xpath('count(preceding-sibling::li)').to_i}."
      end

      # コードの中の ``` で、囲みが終わらないようにする。
      def code
        fence = "`" * [3, *@text.scan(/`{3,}/).map { |run| run.length + 1 }].max
        "#{fence}\n#{@text}\n#{fence}"
      end

      def image
        size = [@node["width"], @node["height"]]
        size = size.all?(/\A[1-9]\d*\z/) ? "{width=#{size.first} height=#{size.last}}" : ""
        caption = @node[BodyImages::CAPTION].presence&.then { |text| "\n: #{text}" }
        "![#{@text.gsub('](', '] (')}](#{@node['src']})#{size}#{caption}"
      end

      def table
        rows = grid.map { |cells| "| #{cells.map { |cell| cell.to_s.gsub('|', '\|') }.join(' | ')} |" }
        rows.insert(1, "|#{' --- |' * grid.first.size}") if headed?
        rows.join("\n")
      end

      def headed?
        @node.at_css("tr").css("td").empty?
      end

      # 結合したセルは、左上だけに文字を入れ、後ろの列がずれないようにする。
      def grid
        @grid ||= begin
          rows = @node.css("tr")
          lines = Array.new(rows.size) { [] }
          rows.each_with_index { |row, index| row.css("th, td").each { |cell| place(cell, lines.drop(index)) } }
          lines.reject(&:empty?)
        end
      end

      def place(cell, lines)
        first = lines.first.index(nil) || lines.first.size
        columns = first...(first + span(cell, "colspan"))
        lines.first(span(cell, "rowspan")).each { |line| columns.each { |column| line[column] = "" } }
        lines.first[first] = cell.text.squish
      end

      def span(cell, name)
        cell[name].to_i.clamp(1, MAX_SPAN)
      end
    end
  end
end
