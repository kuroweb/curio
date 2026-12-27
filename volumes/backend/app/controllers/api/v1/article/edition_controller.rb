module Api
  module V1
    module Article
      class EditionController < Api::ApplicationController
        include ArticleJson

        ARTICLE_ASSOCIATIONS = [:preview, :thumbnail, { entries: :source }].freeze

        def show
          edition = Edition.latest_published
          render json: { edition: edition && { issued_on: edition.issued_on, topics: topics_json(edition) } }
        end

        private

        # 載せた記事が情報源と一緒にすべて消えた話題は、開く先がないので出さない。
        def topics_json(edition)
          topics = edition.topics.preload(edition_articles: { article: ARTICLE_ASSOCIATIONS })
          topics.reject { |topic| topic.edition_articles.empty? }.map do |topic|
            topic.as_json(only: %w[id section headline summary reason])
                 .merge("articles" => topic.edition_articles.map { |link| article_json(link.article) })
          end
        end
      end
    end
  end
end
