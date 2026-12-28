class Article
  module Crawling
    # 記事のページの本文を保存する。
    class PageBodyWriter
      MAX_LENGTH = 20_000

      def initialize(article_id)
        @article_id = article_id
      end

      def save(page)
        attributes = { article_id: @article_id, page_body: page.text.first(MAX_LENGTH),
                       page_body_html: page.html }
        ArticleContent.upsert(attributes, unique_by: :article_id) # rubocop:disable Rails/SkipsModelValidations -- 情報源の取得と同時に保存しても1行にする
        list_images
      end

      # 続きのページは、画面に出す本文にだけ足す。
      def append(page)
        content = ArticleContent.find_by!(article_id: @article_id)
        content.update!(page_body_html: TextLimit.call("#{content.page_body_html}#{page.html}"))
        list_images
      end

      private

      def list_images
        BodyImage::Writer.call(ArticleContent.find_by!(article_id: @article_id))
      end
    end
  end
end
