class Article
  module Crawling
    # Togetter のまとめの投稿を、X の公式の埋め込みの形に揃える。
    class TogetterPosts
      POSTS = ".tweet_box .list_box:has(.tweet)".freeze
      # まとめた人が、投稿の間に書いた見出しと文。目次は除く。
      NOTES = ".tweet_box .type_markdown > *:not(nav)".freeze

      NEXT = 'link[rel="next"]'.freeze
      MAX_PAGES = 5

      # 読む続きのページの URL。なければ nil。
      def self.next_url(html, base:)
        return if html.css(POSTS).empty?

        url = InlineHtml.url(html.at_css(NEXT)&.[]("href"), base:)
        return if url.nil? || Addressable::URI.parse(url).host != Addressable::URI.parse(base).host

        # 前のページを指していると、読み終わらなくなる。
        url if later?(url, than: base) && page_number(url) <= MAX_PAGES
      end

      def self.later?(url, than:)
        url.present? && page_number(url) > page_number(than)
      end

      def self.page_number(url)
        (url[/[?&]page=(\d+)/, 1] || 1).to_i
      end
      private_class_method :page_number

      def self.call(...)
        new(...).call
      end

      def initialize(html)
        @html = html
      end

      # まとめのページでなければ nil。
      def call
        return if @html.css(POSTS).empty?

        TogetterImages.call(@html)
        root = Nokogiri::HTML5.fragment("")
        @html.css("#{POSTS}, #{NOTES}").each { |node| root.add_child(node.at_css(".tweet") ? quote(node) : note(node)) }
        root
      end

      private

      def note(node)
        node.css("button").remove
        node
      end

      def quote(post)
        text = post.at_css(".tweet")
        # 投稿の改行は、br ではなく改行の文字で書かれている。
        text.xpath(".//text()[normalize-space()]")
            .each { |node| node.replace(ERB::Util.h(node.text).gsub(/\s*\n\s*/, "<br>")) }
        photos = post.css(".list_photo img").to_html
        body = "<p>#{text.inner_html}</p>#{photos}#{author(post)}#{posted(post)}"
        "<blockquote class=\"twitter-tweet\">#{body}</blockquote>"
      end

      def author(post)
        name = post.at_css(".user_link strong")&.text.to_s.squish
        "&mdash; #{ERB::Util.h(name)} (#{ERB::Util.h(post.at_css('.status_name')&.text.to_s.squish)}) "
      end

      def posted(post)
        post.at_css(".status a.link")&.to_html
      end
    end
  end
end
