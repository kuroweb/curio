class Article
  module DetailedDigest
    # 本文の HTML から、LLM に渡す文字だけを取り出す。画像と埋め込みは渡さない。
    class SourceText
      EMBED = "p[data-kind=embed]".freeze
      LINES = "h1, h2, h3, h4, h5, h6, p, li, dt, dd, figcaption, caption, summary, header, pre, tr, br".freeze
      CELLS = "td, th".freeze
      OUTSIDE_CODE = ".//text()[not(ancestor::pre)]".freeze

      def self.call(html)
        fragment = Nokogiri::HTML5.fragment(html.to_s)
        fragment.css(EMBED).each(&:unlink)
        # HTML の字下げや改行は、画面には出ない。
        fragment.xpath(OUTSIDE_CODE).each { |text| text.content = text.content.gsub(/\s+/, " ") }
        separate(fragment)
        fragment.text.gsub(/[^\S\n]+$/, "").gsub(/\n{2,}/, "\n").strip
      end

      # ブロックやセルの境目を残さないと、前後の文がつながる。
      def self.separate(fragment)
        fragment.css(CELLS).each { |cell| cell.after(" ") }
        fragment.css(LINES).each { |node| node.before("\n").after("\n") }
      end
      private_class_method :separate
    end
  end
end
