class Article
  module Crawling
    class PageParser
      # 投稿者や日付だけの段落を除く。
      MIN_PARAGRAPH_LENGTH = 40
      IMAGES = 'meta[property="og:image"], meta[name="og:image"], meta[name="twitter:image"]'.freeze
      BODIES = ["article", "main, [role=main]", "body"].freeze
      FIGURE = "figure:not(:has(pre)):not(:has(table))".freeze
      NOT_BODY = "nav, header, footer, aside, form, button, script, style, template, noscript, #comments, " \
                 "section[class*=comments], figcaption, #{FIGURE}".freeze
      URL_ONLY = %r{\Ahttps?://\S+\z}

      Page = Data.define(:text, :readable, :html, :next_url, :lead, :image_url, :image_error, :published_at) do
        def initialize(readable: nil, html: nil, next_url: nil, image_error: nil, published_at: nil, **) = super
      end

      def self.call(...)
        new(...).call
      end

      # 大きな PDF などを読み込んで制限時間を使い切らないよう、本文を取る前にも呼ぶ。
      def self.check_headers(headers)
        return if headers["content-type"].to_s.match?(/html/i)

        raise Source::Crawling::UnreadableError, "記事のページが HTML ではありません"
      end

      def self.paragraph(node)
        text = node.text.squish
        text if text.length >= MIN_PARAGRAPH_LENGTH && !text.match?(URL_ONLY)
      end

      def initialize(document)
        @document = document
      end

      def call
        self.class.check_headers(@document.headers)
        html = parsed_html
        # JSON-LD の script は、prepare で消える。
        published_at = published_at(html)
        page_html = PageHtml.new(html, base: @document.url)
        prepare(html)
        Page.new(**image(html), published_at:, lead: lead(html), **body(html, page_html))
      rescue ArgumentError
        # 入れ子が深すぎる HTML と、知らない文字コードは Nokogiri が解析を断る。
        raise Source::Crawling::Error, "記事のページを読み取れませんでした"
      end

      private

      def parsed_html
        encoding = @document.headers["content-type"][/charset=["']?([\w-]+)/i, 1]
        Nokogiri::HTML5.parse(@document.body, encoding:)
      end

      def image(html)
        value = html.css(IMAGES).filter_map { |meta| meta["content"].presence }.first
        image_url = Source::Crawling::ImageUrl.call(value, base: @document.url)
        { image_url:, image_error: ("記事のページが示す画像の URL を使えません" if value && image_url.nil?) }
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

      def unwrap_figures(html)
        html.css(FIGURE).reverse_each { |figure| figure.replace(figure.css("img")) if figure.at_css("img") }
      end

      def prepare(html)
        TogetterImages.call(html)
        BodyImages.call(html, base: @document.url)
        unwrap_figures(html)
        html.css(NOT_BODY).remove
        outermost(html.css("article")).each { |article| remove_nested_articles(article) }
        html.css("br, div, p").each { |node| node.add_next_sibling(Nokogiri::XML::Text.new("\n", html)) }
      end

      # 本文のある article の中の article は、関連記事かコメント。外側が枠だけのページでは、中が本文になる。
      def remove_nested_articles(article)
        nested = article.css("article")
        own = article.css("p").reject { |node| nested.any? { |inner| node.ancestors.include?(inner) } }
        return nested.remove if own.any? { |node| self.class.paragraph(node) }

        outermost(nested).each { |inner| remove_nested_articles(inner) }
      end

      def lead(html)
        BODIES.lazy.map { |body| paragraphs(html.css(body)) }.find(&:any?)&.join(" ")
      end

      def paragraphs(bodies)
        bodies.css("p").filter_map { |node| self.class.paragraph(node) }
      end

      def body(html, page_html)
        body = candidates(html).lazy.filter_map { |bodies| PageBody.call(outermost(bodies)) }.first
        return { text: nil } unless body

        { text: body[:text], readable: without_title(body[:readable], html), **page_html.call(body[:nodes]) }
      end

      # 段落のない article は、本文の外のカードのことがあるので、段落のあるほうを先に選ぶ。
      def candidates(html)
        BODIES.map { |body| html.css(body) }.partition { |bodies| paragraphs(bodies).any? }.flatten(1)
      end

      # 画面では、題名を本文の外に出す。
      def without_title(readable, html)
        images, title = readable.match(/\A((?:(?:!\[|: ).*\n)*)# (.+)\n/)&.captures
        return readable unless title && html.at_css("title")&.text.to_s.squish.include?(title)

        readable.delete_prefix("#{images}# #{title}\n").prepend(images)
      end

      def outermost(bodies)
        bodies.reject { |body| body.ancestors.any? { |node| bodies.include?(node) } }
      end
    end
  end
end
