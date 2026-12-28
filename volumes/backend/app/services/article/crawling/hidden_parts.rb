class Article
  module Crawling
    # 元のページで見えない要素を選ぶ。見えないと判断する条件は、Mozilla Readability にならう。
    class HiddenParts
      HIDDEN = "[hidden], [aria-hidden=true], dialog, [role=dialog], [role=alertdialog], [role=tooltip], " \
               ".invisible".freeze
      NOT_DISPLAYED = /display\s*:\s*none/i
      HIDDEN_STYLE = /#{NOT_DISPLAYED}|visibility\s*:\s*hidden/i
      PANELS = %w[region tabpanel].freeze

      def self.call(...)
        new(...).call
      end

      def initialize(html)
        @html = html
      end

      def call
        styled = @html.css("[style]").select { |node| hidden_style?(node) }
        (@html.css(HIDDEN).to_a | styled).reject { |node| panel?(node) }
      end

      private

      # 埋め込みは、読み込み終わるまで見えないように書かれていることがある。
      def hidden_style?(node)
        node["style"].match?(EmbedLink::ELEMENTS.include?(node.name) ? NOT_DISPLAYED : HIDDEN_STYLE)
      end

      # 押すと開く折りたたみとタブの中の文章は、元のページで読める。
      def panel?(node)
        return false unless PANELS.include?(node["role"]) || controlled_ids.include?(node["id"])

        node.css("p").any? { |paragraph| PageParser.paragraph(paragraph) }
      end

      def controlled_ids
        @controlled_ids ||= @html.css("[aria-controls]").flat_map { |node| node["aria-controls"].split }.to_set
      end
    end
  end
end
