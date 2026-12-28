module Api
  module V1
    module Article
      module ArticleJson
        private

        def article_json(article)
          article.as_json(only: %w[id title published_at posted_at]).merge(
            "url" => article.url,
            "excerpt" => article.preview&.excerpt,
            "digest" => digest_json(article.digest),
            "thumbnail_url" => article.thumbnail && api_v1_article_article_thumbnail_path(article),
            "read" => article.read_at.present?,
            "saved" => article.saved_at.present?,
            "sources" => sources_json(article),
            "social_counts" => social_counts_json(article),
            **labels_json(article)
          )
        end

        def labels_json(article)
          { "kind" => article.digest&.kind, "fields" => article.fields.as_json(only: %w[id name]) }
        end

        def sources_json(article)
          article.entries.sort_by(&:id).map(&:source).uniq.as_json(only: %w[id name])
        end

        def social_counts_json(article)
          counts = article.social_counts.select(&:count)
          ArticleSocialCount.kinds.keys.filter_map { |kind| counts.find { |count| count.kind == kind } }
                            .as_json(only: %w[kind count])
        end

        def digest_json(digest)
          digest.as_json(only: %w[title summary]) if digest&.summary || digest&.title
        end
      end
    end
  end
end
