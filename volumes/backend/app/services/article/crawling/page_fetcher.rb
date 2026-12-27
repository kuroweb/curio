class Article
  module Crawling
    # 記事のページ、続きのページ、X のポストを取り、読み取る。
    class PageFetcher
      PAGE_REQUEST = { accept: Source::Crawling::HtmlParser::ACCEPT, max_bytes: 5.megabytes }.freeze
      X_POST_REQUEST = { accept: "application/json", max_bytes: 1.megabyte }.freeze

      def self.call(preview)
        url = preview.target_url
        return XPostParser.call(Source::Crawling::Crawler.call(url, **X_POST_REQUEST)) if preview.article.x_post?

        document = Source::Crawling::Crawler.call(url, **PAGE_REQUEST) { |headers| PageParser.check_headers(headers) }
        PageParser.call(document)
      end
    end
  end
end
