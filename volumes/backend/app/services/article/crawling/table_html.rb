class Article
  module Crawling
    # 表を、見出しの行と結合したセルを残した HTML にする。
    class TableHtml
      # 壊れた HTML の大きな値で、表が際限なく広がるのを防ぐ。
      MAX_SPAN = 50

      def self.call(...)
        new(...).call
      end

      def initialize(node, &content)
        @node = node
        @content = content
      end

      def call
        heads = rows.take_while { |row| row.css("td").empty? }
        html = "#{section('thead', heads)}#{section('tbody', rows.drop(heads.size))}"
        html.empty? ? "" : "<table>#{caption}#{html}</table>"
      end

      private

      def rows
        @rows ||= @node.css("tr").reject { |row| row.text.blank? && row.at_css("img").nil? }
      end

      def section(name, rows)
        rows.any? ? "<#{name}>#{rows.map { |row| row(row) }.join}</#{name}>" : ""
      end

      def caption
        node = @node.at_css("caption")
        "<caption>#{@content.call(node)}</caption>" if node && node.text.present?
      end

      def row(node)
        "<tr>#{node.css('th, td').map { |cell| cell(cell) }.join}</tr>"
      end

      def cell(node)
        spans = %w[colspan rowspan].filter_map do |name|
          span = node[name].to_i.clamp(1, MAX_SPAN)
          %( #{name}="#{span}") if span > 1
        end
        "<#{node.name}#{spans.join}>#{@content.call(node)}</#{node.name}>"
      end
    end
  end
end
