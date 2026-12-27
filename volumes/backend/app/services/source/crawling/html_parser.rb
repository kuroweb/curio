class Source
  module Crawling
    class HtmlParser < Parser
      ACCEPT = "text/html, application/xhtml+xml;q=0.9".freeze
      HEADINGS = "h1, h2, h3, h4, h5, h6".freeze
      # 公開日の分からない記事は、どれが古いか分からず、記事のページをすべて読むことになるので、少なくする。
      MAX_UNDATED_ITEMS = 20

      private

      def entries
        links = html.css(@link_selector).filter_map { |node| absolute_url(node["href"])&.then { |url| [node, url] } }
        links.tap { @urls = urls_by_ancestor(links) }
      rescue ArgumentError, Nokogiri::SyntaxError
        # 入れ子が深すぎる HTML と、知らない文字コードは Nokogiri が解析を断る。
        raise Error, "一覧のページを読み取れませんでした"
      end

      def urls_by_ancestor(links)
        links.each_with_object({}) do |(link, url), urls|
          normalized_url = normalize_url(url)
          link.ancestors.each { |ancestor| (urls[ancestor.pointer_id] ||= Set.new) << normalized_url }
        end
      end

      def html
        content_type = @document.headers["content-type"].to_s
        raise Error, "HTML のページではありません" unless content_type.match?(/html/i)

        Nokogiri::HTML5.parse(@document.body, encoding: content_type[/charset=["']?([\w-]+)/i, 1])
      end

      def build_item((link, url))
        title = text((link.at_css(HEADINGS) || link).inner_html).truncate(MAX_TITLE_LENGTH)
        return if title.empty?

        normalized_url = normalize_url(url)
        Item.new(identifier: url_identifier(normalized_url), url:, normalized_url:, title:, body: nil, image_url: nil,
                 published_at: published_at(link))
      end

      # ほかの記事へのリンクを含まない範囲で、リンクにいちばん近い日付を使う。
      def published_at(link)
        ancestors = link.ancestors.take_while { |node| only_link_in?(node) }
        [link, *ancestors].lazy.filter_map { |node| date_in(node) }.first
      end

      def only_link_in?(node)
        %w[main body].exclude?(node.name) && @urls[node.pointer_id].one?
      end

      def date_in(node)
        times = node.css("time").flat_map { |time| [time["datetime"], time.text] }
        [*times, *node.xpath(".//text()").map(&:text)].lazy.filter_map { |value| PublishedDate.call(value) }.first
      end

      def newest(items)
        dated, undated = items.partition(&:published_at)
        super(dated) + undated.first(MAX_UNDATED_ITEMS)
      end
    end
  end
end
