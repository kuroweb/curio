module Api
  module V1
    module Article
      module ArticleJson
        private

        def article_json(article)
          entries = article.entries.sort_by(&:id)
          article.as_json(only: %w[id title published_at posted_at]).merge(
            "url" => entries.filter_map(&:url).first,
            "read" => article.read_at.present?,
            "sources" => entries.map(&:source).uniq.as_json(only: %w[id name])
          )
        end
      end
    end
  end
end
