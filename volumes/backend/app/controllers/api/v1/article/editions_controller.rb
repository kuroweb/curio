module Api
  module V1
    module Article
      class EditionsController < Api::ApplicationController
        include ArticleJson

        ARTICLE_ASSOCIATIONS = [:preview, :thumbnail, { entries: :source }].freeze

        def index
          page = ::Article::Search::EditionArchive.call(cursor: params.permit(:cursor)[:cursor])
          editions = page.editions.map { |summary| summary_json(summary) }
          render json: { editions:, next_cursor: page.next_cursor }
        end

        def latest
          edition = Edition.published.newest_first.first
          render json: { edition: edition && edition_json(edition) }
        end

        def show
          render json: edition_json(Edition.published.find_by!(issued_on: params.expect(:issued_on)))
        end

        private

        def summary_json(summary)
          { issued_on: summary.issued_on, headline: summary.topics.first&.headline,
            topics: summary.topics.as_json(only: %w[id section headline]),
            lead_article: summary.lead_article && article_json(summary.lead_article) }
        end

        def edition_json(edition)
          topics = edition.topics.with_articles.preload(edition_articles: { article: ARTICLE_ASSOCIATIONS })
          edition.as_json(only: "issued_on", methods: %i[previous_issued_on next_issued_on])
                 .merge("topics" => topics.map { |topic| topic_json(topic) })
        end

        def topic_json(topic)
          topic.as_json(only: %w[id section headline summary reason])
               .merge("articles" => topic.edition_articles.map { |link| article_json(link.article) })
        end
      end
    end
  end
end
