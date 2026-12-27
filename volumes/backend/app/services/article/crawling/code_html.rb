class Article
  module Crawling
    # コードを、行の並びと、ページが示す言語だけを残した HTML にする。
    class CodeHtml
      LINE_NUMBERS = ".line-numbers, .line-numbers-rows, .lineno, .linenos, .ln".freeze
      LANGUAGE_ATTRIBUTES = %w[data-lang data-language language].freeze
      LANGUAGE_CLASS = /(?:\A|\s)(?:language|lang|highlight-source)-([\w+#.-]+)/
      # 言語の名前は、コードを囲む要素に書くことがある。
      MAX_ANCESTORS = 4

      def self.call(...)
        new(...).call
      end

      def initialize(node)
        @node = node
      end

      def call
        @node.css(LINE_NUMBERS).remove
        @node.css("br").each { |node| node.replace("\n") }
        code = @node.text.sub(/\A\s*\n/, "").rstrip
        # 行番号だけの列は除く。
        return "" unless code.match?(/[^\d\s]/)

        "<pre><code#{%( data-language="#{ERB::Util.h(language)}") if language}>#{ERB::Util.h(code)}</code></pre>"
      end

      private

      def language
        @language ||= [@node, *@node.css("code").first(1), *@node.ancestors.first(MAX_ANCESTORS)]
                      .select(&:element?).lazy.filter_map { |node| language_of(node) }.first
      end

      def language_of(node)
        value = LANGUAGE_ATTRIBUTES.filter_map { |name| node[name].presence }.first
        (value || node["class"].to_s[LANGUAGE_CLASS, 1])&.downcase
      end
    end
  end
end
