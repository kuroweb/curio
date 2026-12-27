class Article
  module Crawling
    # X の公式の埋め込みの形で書かれたポストを、発言者、日時、本文の分かる HTML にする。
    class PostHtml
      AUTHOR = /\A[—–-]\s*(.+?)\s*\(@(\w+)\)\z/

      def self.call(...)
        new(...).call
      end

      def initialize(quote, base:, &blocks)
        @quote = quote
        @base = base
        @blocks = blocks
      end

      # ポストの形でなければ nil。
      def call
        return unless @quote["class"].to_s.split.include?("twitter-tweet")

        name, handle = @quote.xpath("text()").map(&:text).join.squish.match(AUTHOR)&.captures
        return unless name

        header = header(name, handle)
        @quote.xpath("text() | a").each(&:unlink)
        "<article>#{header}#{@blocks.call(@quote)}</article>"
      end

      private

      def header(name, handle)
        posted = InlineHtml.call(@quote.xpath("a[last()]"), base: @base)
        author = %(<strong>#{ERB::Util.h(name)}</strong> <a href="https://x.com/#{handle}">@#{handle}</a>)
        "<header>#{[author, posted.presence].compact.join(' ')}</header>"
      end
    end
  end
end
