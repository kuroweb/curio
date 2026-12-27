class Article
  module Crawling
    # 公式の oEmbed の応答から、ポストの本文を取り出す。
    class XPostParser
      ENDPOINT = "https://publish.x.com/oembed".freeze

      def self.url_for(post_url)
        "#{ENDPOINT}?#{{ url: post_url, omit_script: 1 }.to_query}"
      end

      def self.call(...)
        new(...).call
      end

      def initialize(document)
        @document = document
      end

      def call
        embed = JSON.parse(@document.body.dup.force_encoding(Encoding::UTF_8).scrub)
        author, html = embed.fetch_values("author_name", "html")
        text = text(author, html)
        PageParser::Page.new(text:, html: BodyHtml.parse(html, base: ENDPOINT), lead: text, image_url: nil)
      rescue JSON::ParserError, KeyError, NoMethodError, TypeError, ArgumentError
        raise Source::Crawling::Error, "X のポストとして読み取れませんでした"
      end

      private

      def text(author, html)
        paragraphs = Nokogiri::HTML5.fragment(html.delete("\u0000")).css("blockquote > p")
        raise TypeError if paragraphs.empty?

        # 画像と引用元へのリンクは短縮 URL で書かれ、読んでも行き先が分からない。
        paragraphs.css('a[href^="https://t.co/"]').remove
        paragraphs.css("br").each { |node| node.replace("\n") }
        body = paragraphs.map(&:text).join("\n").squish
        "#{author.delete("\u0000").squish}: #{body}" if body.present?
      end
    end
  end
end
