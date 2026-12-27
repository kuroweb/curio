class Article
  module Crawling
    # 記事のページの本文を保存する。
    class PageBodyWriter
      MAX_LENGTH = 20_000

      def initialize(article_id)
        @article_id = article_id
      end

      def save(page)
        write(page_body: page.text.first(MAX_LENGTH), page_body_html: page.html)
      end

      def fill_html(page)
        write(page_body_html: page.html)
      end

      # 続きのページは、画面に出す本文にだけ足す。
      def append(page)
        content = ArticleContent.find_by!(article_id: @article_id)
        content.update!(page_body_html: TextLimit.call("#{content.page_body_html}#{page.html}"))
      end

      private

      def write(**attributes)
        ArticleContent.upsert({ article_id: @article_id, **attributes }, unique_by: :article_id) # rubocop:disable Rails/SkipsModelValidations -- 情報源の取得と同時に保存しても1行にする
      end
    end
  end
end
