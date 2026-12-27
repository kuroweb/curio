class Article
  module Crawling
    # 動画などの埋め込みを、元のページへのリンクにする。
    class EmbedLink
      ELEMENTS = %w[iframe video audio embed object].freeze
      YOUTUBE = %r{\Ahttps://www\.youtube(?:-nocookie)?\.com/embed/([\w-]{11}).*}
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
        return "" if url.nil? || %w[width height].any? { |name| @node[name].to_s.match?(/\A[01](?:px)?\z/) }

        title = @node["title"].to_s.squish.presence || url.sub(%r{\Ahttps?://(?:www\.)?}, "")
        %(<p data-kind="embed"><a href="#{ERB::Util.h(url)}">#{ERB::Util.h(title.truncate(MAX_TITLE_LENGTH))}</a></p>)
      end

      private

      def url
        @url ||= InlineHtml.url(source, base: @base)&.sub(YOUTUBE, 'https://www.youtube.com/watch?v=\1')
      end

      # Zenn は、埋め込んだページの URL を data-content に符号化して書く。
      def source
        content = CGI.unescape(@node["data-content"].to_s)
        return content if content.match?(%r{\Ahttps?://})

        [@node["src"], @node["data-src"], @node["data"], @node.at_css("source")&.[]("src")].find(&:present?)
      end
    end
  end
end
