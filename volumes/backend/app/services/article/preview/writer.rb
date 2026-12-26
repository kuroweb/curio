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
        preview.excerpt = Excerpt.call(@body, title: @article.title) || preview.excerpt
        preview.image_url ||= @image_url
        preview.save!
      end
    end
  end
end
