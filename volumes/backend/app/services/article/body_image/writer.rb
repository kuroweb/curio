class Article
  module BodyImage
    # 記事の画面に出す本文から、大きさの分からない画像を選び、調べる予定を入れる。
    class Writer
      # 画像の配信元に、1つの記事のために何十回も取りに行かない。
      MAX_COUNT = 20
      # 取りに行っても、Syncer は大きさを使わない。
      SVG = /\.svg(?:[?#]|\z)/i

      def self.call(...)
        new(...).call
      end

      def initialize(content)
        @content = content
        @images = ArticleImage.where(article_id: content.article_id)
      end

      # 取得のたびに URL の変わる画像があっても増え続けないよう、いまの本文になくても、調べに行った分は数える。
      def call
        @images.where(attempt_count: 0).where.not(url: unsized_urls).delete_all
        rows = new_urls.map { |url| { article_id: @content.article_id, url:, next_fetch_at: Time.current } }
        ArticleImage.insert_all(rows) if rows.any? # rubocop:disable Rails/SkipsModelValidations -- 同時に保存しても1行にする
      end

      private

      def new_urls
        listed = @images.pluck(:url)
        (unsized_urls - listed).first([MAX_COUNT - listed.size, 0].max)
      end

      def unsized_urls
        @unsized_urls ||= Nokogiri::HTML5.fragment(@content.displayed_body.to_s).css("img:not([width])")
                                         .pluck("src").uniq.grep_v(SVG)
      end
    end
  end
end
