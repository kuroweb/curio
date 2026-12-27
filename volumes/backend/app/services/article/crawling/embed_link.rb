class Article
  module Crawling
    # 動画などの埋め込みを、元のページへのリンクにする。図の元の文は、コードにする。
    class EmbedLink
      ELEMENTS = %w[iframe video audio embed object].freeze
      YOUTUBE = %r{\Ahttps://www\.youtube(?:-nocookie)?\.com/embed/([\w-]{11}).*}
      ZENN_DIAGRAM = %r{\Ahttps://embed\.zenn\.studio/mermaid\b}
      MAX_TITLE_LENGTH = 80

      def self.call(...)
        new(...).call
      end

      def initialize(node, base:)
        @node = node
        @base = base
      end

      # 読み取れる URL がないものと、計測用の見えない枠は、出さない。
      def call
        return "" if url.nil? || hidden?
        return diagram if @node["src"].to_s.match?(ZENN_DIAGRAM)

        %(<p data-kind="embed"><a href="#{ERB::Util.h(url)}">#{ERB::Util.h(title.truncate(MAX_TITLE_LENGTH))}</a></p>)
      end

      private

      def hidden?
        %w[width height].any? { |name| @node[name].to_s.match?(/\A[01](?:px)?\z/) }
      end

      def title
        @node["title"].to_s.squish.presence || url.sub(%r{\Ahttps?://(?:www\.)?}, "")
      end

      def diagram
        return "" if content.blank?

        %(<pre><code data-language="mermaid">#{ERB::Util.h(content.strip)}</code></pre>)
      end

      def url
        @url ||= InlineHtml.url(source, base: @base)&.sub(YOUTUBE, 'https://www.youtube.com/watch?v=\1')
      end

      # Zenn は、埋め込んだページの URL や図の元の文を、data-content に符号化して書く。
      def content
        CGI.unescapeURIComponent(@node["data-content"].to_s)
      end

      def source
        return content if content.match?(%r{\Ahttps?://})

        [@node["src"], @node["data-src"], @node["data"], @node.at_css("source")&.[]("src")].find(&:present?)
      end
    end
  end
end
