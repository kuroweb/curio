class Article
  module Crawling
    # 本文の HTML を、許可したタグと属性だけで組み立て直す。
    class BodyHtml
      # 画面に見えない文字と、操作のための部品。
      REMOVED = "script, style, template, noscript, nav, header, footer, form, button, input, select, textarea, svg, " \
                "#comments, section[class*=comments], article article, [aria-hidden=true], .sr-only, " \
                ".visually-hidden".freeze

      def self.call(...)
        new(...).call
      end

      # 入れ子が深すぎる HTML は Nokogiri が解析を断る。
      def self.parse(html, base:)
        call(Nokogiri::HTML5.fragment(html.to_s.scrub.delete("\u0000")), base:)
      rescue ArgumentError
        nil
      end

      def initialize(root, base:)
        @root = root
        @base = base
      end

      # 本文がなければ nil。
      def call
        BodyImages.call(@root, base: @base)
        remove_images
        @root.css(REMOVED).remove
        TextLimit.call(BlockHtml.call(@root, base: @base)).presence
      end

      private

      # 文章と一緒にリンクで包まれた画像は、別の記事への案内に付いている。くり返す画像は飾りのことが多い。
      def remove_images
        @root.css("a[href] img").each { |image| image.remove if image.ancestors("a").first.text.present? }
        @root.css("img").group_by { |image| image["src"] }.each_value { |images| images.drop(1).each(&:remove) }
      end
    end
  end
end
