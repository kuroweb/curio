class Article
  module Crawling
    class PageParser
      # 投稿者や日付だけの段落を除く。
      MIN_PARAGRAPH_LENGTH = 40
      IMAGES = 'meta[property="og:image"], meta[name="og:image"], meta[name="twitter:image"]'.freeze
      BODIES = ["article", "main, [role=main]", "body"].freeze
      NOT_BODY = "nav, header, footer, aside, figure, form, script, style, template, noscript".freeze
      URL_ONLY = %r{\Ahttps?://\S+\z}

      Page = Data.define(:text, :image_url)

      def self.call(...)
        new(...).call
      end

      # 大きな PDF などを読み込んで制限時間を使い切らないよう、本文を取る前にも呼ぶ。
      def self.check_headers(headers)
        return if headers["content-type"].to_s.match?(/html/i)

        raise Source::Crawling::Error, "記事のページが HTML ではありません"
      end

      def initialize(document)
        @document = document
      end

      def call
        self.class.check_headers(@document.headers)
        content_type = @document.headers["content-type"]
        html = Nokogiri::HTML5.parse(@document.body, encoding: content_type[/charset=["']?([\w-]+)/i, 1])
        Page.new(image_url: image_url(html), text: text(html))
      rescue ArgumentError
        # 入れ子が深すぎる HTML と、知らない文字コードは Nokogiri が解析を断る。
        raise Source::Crawling::Error, "記事のページを読み取れませんでした"
      end

      private

      def image_url(html)
        value = html.css(IMAGES).filter_map { |meta| meta["content"].presence }.first
        Source::Crawling::ImageUrl.call(value, base: @document.url)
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
