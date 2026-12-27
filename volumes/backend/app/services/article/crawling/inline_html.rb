class Article
  module Crawling
    # 本文の文字を、許可した飾りとリンクだけを残した HTML にする。
    class InlineHtml
      TAGS = { "b" => "strong", "strong" => "strong", "i" => "em", "em" => "em", "s" => "del", "strike" => "del",
               "del" => "del", "code" => "code", "tt" => "code", "samp" => "code", "kbd" => "kbd", "sub" => "sub",
               "sup" => "sup", "mark" => "mark" }.freeze
      EDGE = /\A(?:\s|<br>)+|(?:\s|<br>)+\z/
      MAX_URL_LENGTH = 8000

      def self.call(...)
        new(...).call
      end

      def self.url(value, base:)
        # ページの中の位置へのリンクは、curio の画面では行き先がない。
        return if value.blank? || value.strip.start_with?("#")

        uri = Addressable::URI.join(base, value.strip)
        uri.to_s if %w[http https].include?(uri.scheme) && uri.host.present? && uri.to_s.length <= MAX_URL_LENGTH
      rescue Addressable::URI::InvalidURIError
        nil
      end

      def initialize(nodes, base:)
        @nodes = nodes
        @base = base
      end

      def call
        convert(@nodes).gsub(EDGE, "")
      end

      private

      def convert(nodes)
        nodes.map { |node| node.text? ? ERB::Util.h(node.text.gsub(/\s+/, " ")) : element(node) }.join
      end

      def element(node)
        return "<br>" if node.name == "br"

        html = convert(node.children)
        return html if html.blank?
        return link(node, html) if node.name == "a"
        # リンクで包んだカードは、中が複数のブロックに分かれている。
        return " #{html} " if BlockHtml::NAMES.include?(node.name)

        name = TAGS[node.name]
        name ? "<#{name}>#{html}</#{name}>" : html
      end

      # 見出しの横の「#」や「¶」は、その見出しへのリンクである。
      def link(node, html)
        return "" if node["href"].to_s.include?("#") && node.text.strip.match?(/\A[#¶§🔗]\z/)

        url = self.class.url(node["href"], base: @base)
        url ? %(<a href="#{ERB::Util.h(url)}">#{html}</a>) : html
      end
    end
  end
end
