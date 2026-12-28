class Article
  module Crawling
    # 図を、画像1枚ずつの figure と、説明にする。
    class FigureHtml
      STYLE_SIZE = /(?:\A|;)\s*(width|height)\s*:\s*([\d.]+px)\s*(?=;|\z)/i
      PIXELS = /\A(\d{1,5}(?:\.\d+)?)(?:px)?\z/
      MAX_SIZE = 99_999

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
        attributes = { "src" => @node["src"], "alt" => @node["alt"].to_s.squish, **size }
        "<figure><img#{attributes.map { |name, value| %( #{name}="#{ERB::Util.h(value)}") }.join}></figure>"
      end

      # 幅と高さのどちらかだけでは、縦横の比が分からない。
      def size
        style = @node["style"].to_s.scan(STYLE_SIZE).to_h
        [@node, style].map { |values| %w[width height].index_with { |name| pixels(values[name]) } }
                      .find { |size| size.values.all? } || {}
      end

      def pixels(value)
        number = value.to_s[PIXELS, 1].to_f.round
        number if number.between?(1, MAX_SIZE)
      end
    end
  end
end
