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
          query = params.permit(:source_id, :unread, :cursor)
          { source_id: query[:source_id], unread: query[:unread] == "true", cursor: query[:cursor] }
        end
      end
    end
  end
end
