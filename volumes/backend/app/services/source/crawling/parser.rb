class Source
  module Crawling
    # 取得方法ごとの Parser が、応答から取り出す entries と、1件を Item にする build_item を持つ。
    class Parser
      ACCEPT = Client::ACCEPT
      MAX_ITEMS = 300
      MAX_TITLE_LENGTH = 500
      MAX_URL_LENGTH = 2000
      MAX_IDENTIFIER_LENGTH = 500
      TRACKING_PARAMETER = /\A(utm_\w+|fbclid|gclid)(=|\z)/i
      BLOCK_ELEMENTS = "p, br, div, li, dt, dd, h1, h2, h3, h4, h5, h6, tr, td, th, pre, blockquote".freeze

      Item = Data.define(:identifier, :url, :normalized_url, :title, :body, :body_html,
                         :image_url, :published_at, :social_counts) do
        def initialize(body_html: nil, social_counts: {}, **) = super
      end

      def self.for(fetch_method)
        { "rss" => RssParser, "html" => HtmlParser, "hacker_news" => HackerNewsParser }.fetch(fetch_method)
      end

      def self.call(...)
        new(...).call
      end

      def initialize(document, link_selector: nil)
        @document = document
        @link_selector = link_selector
      end

      def call
        newest(entries.filter_map { |entry| build_item(entry) }.uniq(&:identifier)).first(MAX_ITEMS)
      end

      private

      # 並びの決まりはないので、日付が揃っているときだけ新しい順にしてから上限で切る。
      def newest(items)
        return items unless items.all?(&:published_at)

        items.sort_by.with_index { |item, index| [-item.published_at.to_f, index] }
      end

      def text(html)
        fragment = Nokogiri::HTML5.fragment(html.to_s.scrub.delete("\u0000"))
        fragment.css("script, style").remove
        fragment.css(BLOCK_ELEMENTS).each { |node| node.add_next_sibling(Nokogiri::XML::Text.new("\n", fragment.document)) }
        fragment.text.squish
      rescue ArgumentError
        # 入れ子が深すぎる HTML は Nokogiri が解析を断る。
        html.gsub(/<[^>]*>/, " ").squish
      end

      def absolute_url(value)
        return if value.blank?

        uri = Addressable::URI.join(@document.url, value.strip)
        url = uri.normalize.to_s
        url if %w[http https].include?(uri.normalized_scheme) && uri.host.present? && url.length <= MAX_URL_LENGTH
      rescue Addressable::URI::InvalidURIError
        nil
      end

      def normalize_url(url)
        return if url.nil?

        x_post_url = XPostUrl.call(url)
        return x_post_url if x_post_url

        uri = Addressable::URI.parse(url)
        parameters = uri.query.to_s.split("&").grep_v(TRACKING_PARAMETER)
        uri.query = parameters.join("&").presence
        uri.to_s
      end

      def social_counts(kind, value)
        { kind => Article::SocialCount::Number.call(value) }.compact
      end

      def url_identifier(normalized_url)
        shorten_identifier("url:#{normalized_url}")
      end

      def shorten_identifier(value)
        value.length > MAX_IDENTIFIER_LENGTH ? "#{value[/\A\w+:/]}#{Digest::SHA256.hexdigest(value)}" : value
      end
    end
  end
end
