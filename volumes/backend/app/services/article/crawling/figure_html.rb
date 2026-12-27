class Article
  module Crawling
    # 図を、画像1枚ずつの figure と、説明にする。
    class FigureHtml
      def self.call(...)
        new(...).call
      end

      def initialize(node, base:, &blocks)
        @node = node
        @base = base
        @blocks = blocks
      end

      # 画像が並ぶ図の説明は、最後の画像に付ける。
      def call
        return image if @node.name == "img"

        caption = @node.at_css("figcaption")&.unlink
        html = @blocks.call(@node)
        text = caption ? InlineHtml.call(caption.children, base: @base) : ""
        return html if html.empty? || text.empty?

        inner = html.end_with?("></figure>") ? html.delete_suffix("</figure>") : "<figure>#{html}"
        "#{inner}<figcaption>#{text}</figcaption></figure>"
      end

      private

      def image
        size = %w[width height].index_with { |name| @node[name].to_s[/\A[1-9]\d{0,4}\z/] }
        size = {} unless size.values.all?
        attributes = { "src" => @node["src"], "alt" => @node["alt"].to_s.squish, **size }
        "<figure><img#{attributes.map { |name, value| %( #{name}="#{ERB::Util.h(value)}") }.join}></figure>"
      end
    end
  end
end
