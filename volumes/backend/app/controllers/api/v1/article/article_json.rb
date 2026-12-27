module Api
  module V1
    module Article
      module ArticleJson
        private

        def article_json(article)
          entries = article.entries.sort_by(&:id)
          article.as_json(only: %w[id title published_at posted_at]).merge(
            "url" => article.url,
            "excerpt" => article.preview&.excerpt,
            "thumbnail_url" => article.thumbnail && api_v1_article_article_thumbnail_path(article),
            "read" => article.read_at.present?,
            "saved" => article.saved_at.present?,
            "sources" => entries.map(&:source).uniq.as_json(only: %w[id name])
          )
        end
      end
    end
  end
end
