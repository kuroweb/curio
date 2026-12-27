class Article
  module Crawling
    class PageParser
      # 投稿者や日付だけの段落を除く。
      MIN_PARAGRAPH_LENGTH = 40
      IMAGES = 'meta[property="og:image"], meta[name="og:image"], meta[name="twitter:image"]'.freeze
      BODIES = ["article", "main, [role=main]", "body"].freeze
      # article の中の article は、関連記事かコメント。
      NOT_BODY = "nav, header, footer, aside, form, button, script, style, template, noscript, article article, " \
                 "#comments, section[class*=comments], figcaption, figure:not(:has(pre)):not(:has(table))".freeze
      URL_ONLY = %r{\Ahttps?://\S+\z}

      Page = Data.define(:text, :lead, :image_url)

      def self.call(...)
        new(...).call
      end

      def self.paragraph(node)
        text = node.text.squish
        text if text.length >= MIN_PARAGRAPH_LENGTH && !text.match?(URL_ONLY)
      end

      def initialize(document)
        @document = document
      end

      def call
        content_type = @document.headers["content-type"].to_s
        raise Source::Crawling::Error, "記事のページが HTML ではありません" unless content_type.match?(/html/i)

        html = Nokogiri::HTML5.parse(@document.body, encoding: content_type[/charset=["']?([\w-]+)/i, 1])
        prepare(html)
        Page.new(image_url: image_url(html), text: text(html), lead: lead(html))
      rescue ArgumentError
        # 入れ子が深すぎる HTML と、知らない文字コードは Nokogiri が解析を断る。
        raise Source::Crawling::Error, "記事のページを読み取れませんでした"
      end

      private

      def image_url(html)
        value = html.css(IMAGES).filter_map { |meta| meta["content"].presence }.first
        value && Source::FeedUrl.call(Addressable::URI.join(@document.url, value.strip).normalize.to_s)
      rescue ArgumentError, Addressable::URI::InvalidURIError
        nil
      end

      def prepare(html)
        html.css(NOT_BODY).remove
        html.css("br, div, p").each { |node| node.add_next_sibling(Nokogiri::XML::Text.new("\n", html)) }
      end

      def lead(html)
        BODIES.lazy.map { |body| paragraphs(html.css(body)) }.find(&:any?)&.join(" ")
      end

      def paragraphs(bodies)
        bodies.css("p").filter_map { |node| self.class.paragraph(node) }
      end

      def text(html)
        BODIES.lazy.filter_map { |body| PageBody.call(outermost(html.css(body))) }.first
      end

      def outermost(bodies)
        bodies.reject { |body| body.ancestors.any? { |node| bodies.include?(node) } }
      end
    end
  end
end
