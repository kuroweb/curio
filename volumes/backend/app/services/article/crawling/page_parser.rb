class Article
  module Crawling
    class PageParser
      # 投稿者や日付だけの段落を除く。
      MIN_PARAGRAPH_LENGTH = 40
      IMAGES = 'meta[property="og:image"], meta[name="og:image"], meta[name="twitter:image"]'.freeze
      BODIES = ["article", "main, [role=main]", "body"].freeze
      NOT_BODY = "nav, header, footer, aside, figure, form, script, style, template, noscript".freeze
      URL_ONLY = %r{\Ahttps?://\S+\z}

      Page = Data.define(:text, :image_url, :published_at)

      def self.call(...)
        new(...).call
      end

      def initialize(document)
        @document = document
      end

      def call
        content_type = @document.headers["content-type"].to_s
        raise Source::Crawling::Error, "記事のページが HTML ではありません" unless content_type.match?(/html/i)

        html = Nokogiri::HTML5.parse(@document.body, encoding: content_type[/charset=["']?([\w-]+)/i, 1])
        Page.new(image_url: image_url(html), published_at: published_at(html), text: text(html))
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

      def published_at(html)
        value = html.at_css('meta[property="article:published_time"]')&.[]("content") || json_ld_date(html)
        Source::Crawling::PublishedDate.call(value)
      end

      def json_ld_date(html)
        html.css('script[type="application/ld+json"]').lazy.flat_map { |script| json_ld_items(script.text) }
            .filter_map { |item| item["datePublished"] if item.is_a?(Hash) }.first
      end

      def json_ld_items(text)
        Array.wrap(JSON.parse(text)).flat_map { |item| (item["@graph"] if item.is_a?(Hash)) || [item] }
      rescue JSON::ParserError
        []
      end

      def text(html)
        html.css(NOT_BODY).remove
        paragraphs = BODIES.lazy.map { |body| paragraphs(html.css(body)) }.find(&:any?)
        paragraphs&.join(" ")
      end

      def paragraphs(bodies)
        texts = bodies.css("p").map { |paragraph| paragraph.text.squish }
        texts.select { |text| text.length >= MIN_PARAGRAPH_LENGTH && !text.match?(URL_ONLY) }
      end
    end
  end
end
