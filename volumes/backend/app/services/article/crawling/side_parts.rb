class Article
  module Crawling
    # 記事のページから、本文に混ざる部品（見えない要素、共有のボタン、別の記事への案内、寄付の案内）を消す。
    # 部品の名前とリンクの割合での見分け方は、Mozilla Readability にならう。
    class SideParts
      # 1枚ずつ見せる写真の並びの、まだ見せていない写真。
      SLIDES = "*[@aria-hidden='true' and (preceding-sibling::* | following-sibling::*)[@aria-hidden='false']]".freeze
      # WordPress のテーマで、横の欄に使う名前。
      SIDEBARS = "div#secondary, div#sidebar".freeze
      # 「follow」や「social」は、「follow-up」のような本文の節にも付くので入れない。
      # id は見出しの文からも作られ、「related-work」のような本文の節に当たるので、class だけを見る。
      NAMES = %w[related recommend recommends recommended recommendation recommendations share sidebar
                 breadcrumb breadcrumbs newsletter sponsor sponsored donate donation tooltip].freeze
      # 段落の中の要素を消すと、用語の説明を付けた言葉のように、文の途中が欠ける。
      SENTENCES = "p, li, td, #{BodyBlocks::HEADINGS.join(', ')}".freeze
      # 「with-sidebar」のような class は、部品ではなく、部品のあるページの本文に付く。
      LAYOUT = %w[and with without has no not].freeze
      CARDS = "article, [class~=card], [class~=teaser]".freeze
      HEADINGS = BodyBlocks::HEADINGS.join(", ").freeze
      TEXTS = "p, li, pre, td".freeze
      # これより多くの文章が入った要素は、名前や状態によらず本文とみなす。
      MIN_MAIN_RATIO = 0.25
      MIN_LINKS = 3
      MIN_LINK_RATIO = 0.7
      # 記事の URL の「membership-price」のような語には当てず、案内のページの名前だけに当てる。
      SUPPORT_URL = %r{[/=](?:donate|donation|subscribe|membership)/?(?:[?&#]|\z)}i
      MAX_SUPPORT_LENGTH = 400

      def self.remove(...)
        new(...).remove
      end

      def initialize(html, base:)
        @html = html
        @base = Addressable::URI.parse(base)
        @length = text_length(html)
      end

      def remove
        show_slides
        sidebars.each(&:unlink)
        [HiddenParts.call(@html), advertisements, named, cards, link_lists, support_requests].each do |nodes|
          nodes.each { |node| node.unlink unless main?(node) }
        end
      end

      private

      def main?(node)
        %w[html body main].include?(node.name) || text_length(node) >= @length * MIN_MAIN_RATIO
      end

      def text_length(node)
        node.css(TEXTS).sum { |text| text.text.length }
      end

      def show_slides
        @html.xpath("//#{SLIDES}").each { |slide| slide.delete("aria-hidden") }
      end

      def sidebars
        @html.css(SIDEBARS).select { |node| text_length(node) * 2 < @length }
      end

      def advertisements
        @html.css("a[rel~=sponsored]").reject do |link|
          in_sentence?(link) || link.at_xpath("../text()[normalize-space()]")
        end
      end

      def named
        @html.css("body [class]").select do |node|
          node["class"].split.any? { |name| part_name?(name.split(/[_-]+/)) } && !in_sentence?(node)
        end
      end

      def in_sentence?(node)
        node.ancestors(SENTENCES).any?
      end

      def part_name?(words)
        words.intersect?(NAMES) && !words.intersect?(LAYOUT)
      end

      # 見出しの全体が、別のページへのリンクになっている。
      def cards
        @html.css(CARDS).select do |card|
          card.at_css("h1").nil? && card.css(HEADINGS).any? { |heading| headline?(heading) }
        end
      end

      def headline?(heading)
        link = heading.at_css("a[href]")
        link.present? && link.text.squish == heading.text.squish && other_page?(link)
      end

      # 同じサイトへのリンクがほとんどの欄。参考資料の一覧は、ほかのサイトへのリンクが多いので残る。
      def link_lists
        @html.css("section, div").select { |node| node.at_css(HEADINGS) && link_list?(node) }
      end

      def link_list?(node)
        links = node.css("a[href]").select { |link| same_site?(link) && other_page?(link) }
        return false if links.size < MIN_LINKS

        links.sum { |link| link.text.squish.length } >= node.text.squish.length * MIN_LINK_RATIO
      end

      # 案内の段落だけを包む枠は、画像や区切り線ごと消す。
      def support_requests
        @html.css("p").select { |node| support_request?(node) }.map do |node|
          node.ancestors.take_while { |parent| parent.element? && parent.css(TEXTS).one? }.last || node
        end
      end

      def support_request?(node)
        node.text.length <= MAX_SUPPORT_LENGTH &&
          node.css("a[href]").any? { |link| link["href"].match?(SUPPORT_URL) && same_site?(link) }
      end

      def other_page?(link)
        url = url_of(link)
        url.present? && url.omit(:fragment) != @base.omit(:fragment)
      end

      def same_site?(link)
        url_of(link)&.host == @base.host
      end

      def url_of(link)
        Addressable::URI.join(@base, link["href"].strip)
      rescue Addressable::URI::InvalidURIError
        nil
      end
    end
  end
end
