module Api
  module V1
    module Article
      class ArticlesController < Api::ApplicationController
        include ArticleJson

        def index
          page = ::Article::Search::Timeline.call(**search_params)
          render json: { articles: page.articles.map do |article|
            article_json(article)
          end, next_cursor: page.next_cursor }
        end

        private

        def search_params
          filters = params.permit(:source_id, :kind, :field_id, :unread, :query, :cursor)
          { **filters.to_h.symbolize_keys, unread: filters[:unread] == "true" }
        end
      end
    end
  end
end
