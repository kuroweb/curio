module Api
  module V1
    module Article
      module TopicJson
        TOPIC_ASSOCIATIONS = [
          :deep_dive, { edition_articles: { article: [:preview, :digest, :thumbnail, { entries: :source }] } }
        ].freeze

        private

        def topic_json(topic)
          topic.as_json(only: %w[id section headline summary reason])
               .merge("has_deep_dive" => topic.deep_dive.present?,
                      "articles" => topic.edition_articles.map { |link| article_json(link.article) })
        end
      end
    end
  end
end
