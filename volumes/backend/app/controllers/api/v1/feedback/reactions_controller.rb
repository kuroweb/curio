module Api
  module V1
    module Feedback
      class ReactionsController < Api::ApplicationController
        def create
          reaction = ::Feedback::Reaction::Writer.call(**reaction_params)
          render json: reaction.as_json(only: %w[id article_id kind created_at]), status: :created
        end

        private

        def reaction_params
          body = params.permit(:article_id, :kind)
          { article_id: body[:article_id], kind: body[:kind] }
        end
      end
    end
  end
end
