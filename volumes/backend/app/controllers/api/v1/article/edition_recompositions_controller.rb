module Api
  module V1
    module Article
      class EditionRecompositionsController < Api::ApplicationController
        LIMIT = 10

        def index
          recompositions = EditionRecomposition.order(id: :desc).limit(LIMIT)
          render json: { recompositions: recompositions.map { |recomposition| recomposition_json(recomposition) },
                         remaining_count: ::Article::EditionRecomposition::Runner.remaining_count }
        end

        def create
          recomposition = ::Article::EditionRecomposition::Writer.call(params.permit(:issued_on)[:issued_on])
          render json: recomposition_json(recomposition), status: :accepted
        end

        private

        def recomposition_json(recomposition)
          recomposition.as_json(only: %w[id issued_on created_at], methods: "status")
                       .merge("error" => recomposition.failure)
        end
      end
    end
  end
end
