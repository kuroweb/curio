class Article
  module DetailedDigest
    # 本文の HTML から、LLM に渡す文字だけを取り出す。画像と埋め込みは渡さない。
    class SourceText
      EMBED = "p.embed".freeze
      LINES = "p, h1, h2, h3, h4, h5, h6, li, dt, dd, pre, blockquote, figcaption, caption, summary, tr, div, br".freeze
      CELLS = "td, th".freeze

      def self.call(html)
        fragment = Nokogiri::HTML5.fragment(html.to_s)
        fragment.css(EMBED).each(&:unlink)
        fragment.css(CELLS).each { |cell| cell.after(" ") }
        # ブロックの境目を残さないと、前後の文がつながる。
        fragment.css(LINES).each { |node| node.before("\n").after("\n") }
        fragment.text.gsub(/[^\S\n]+$/, "").gsub(/\n{2,}/, "\n").strip
      end
    end
  end
end
