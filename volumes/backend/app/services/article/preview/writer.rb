class Article
  module Preview
    class Writer
      def self.call(...)
        new(...).call
      end

      def initialize(article, body:, image_url:)
        @article = article
        @body = body
        @image_url = image_url
      end

      def call
        preview = ArticlePreview.create_with(next_fetch_at: Time.current).find_or_create_by!(article_id: @article.id)
        add_image_url(preview) if @image_url && preview.image_url.nil?
        preview.excerpt = Excerpt.call(@body, title: @article.title) || preview.excerpt
        preview.save!
      end

      private

      # 記事のページを先に読み終えていると、画像を取りに行く予定がない。読み終える処理と重なっても見落とさないようロックする。
      def add_image_url(preview)
        preview.lock!
        return if preview.image_url

        preview.image_url = @image_url
        preview.assign_attributes(next_fetch_at: Time.current, attempt_count: 0) if preview.next_fetch_at.nil?
      end
    end
  end
end
