module Api
  module V1
    module Article
      class SavedArticlesController < Api::ApplicationController
        include ArticleJson

        def index
          page = ::Article::Search::SavedList.call(cursor: params.permit(:cursor)[:cursor])
          render json: { articles: page.articles.map { |article| article_json(article) }, next_cursor: page.next_cursor }
        end

        def update
          save_article(true)
        end

        def destroy
          save_article(false)
        end

        private

        def save_article(saved)
          ::Article::Saved::Writer.call(::Article.find(params.expect(:article_id)), saved:)
          head :no_content
        end
      end
    end
  end
end
