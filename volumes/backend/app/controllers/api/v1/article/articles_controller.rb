module Api
  module V1
    module Article
      class ArticlesController < Api::ApplicationController
        include ArticleJson

        def index
          page = ::Article::Search::Timeline.call(**search_params)
          render json: { articles: page.articles.map do |article|
            article_json(article).merge("match_excerpt" => page.match_excerpts[article.id])
          end, next_cursor: page.next_cursor }
        end

        def show
          article = ::Article.preload(::Article::LISTED_ASSOCIATIONS).find(params.expect(:id))
          content = article.content
          body = { body: ::Article::BodyImage::Sizer.call(content&.displayed_body, article:), body_truncated: content&.displayed_body_truncated? || false }
          render json: article_json(article).merge(body)
        end

        private

        def search_params
          filters = params.permit(:source_id, :field_id, :tab_id, :unread, :query, :cursor)
          { **filters.to_h.symbolize_keys, unread: filters[:unread] == "true" }
        end
      end
    end
  end
end
