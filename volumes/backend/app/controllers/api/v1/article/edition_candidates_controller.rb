module Api
  module V1
    module Article
      class EditionCandidatesController < Api::ApplicationController
        include ArticleJson

        def index
          issued_on = ::Article::EditionRecomposition::IssueDate.call(params.expect(:issued_on))
          selection = ::Article::Edition::CandidateSelector.call(issued_on:, base_time: Edition.opening_time(issued_on))
          articles = ::Article.where(id: selection.articles).newest_first.preload(::Article::LISTED_ASSOCIATIONS)
          render json: { articles: articles.map { |article| article_json(article) },
                         omitted_count: selection.omitted_ids.size }
        end
      end
    end
  end
end
