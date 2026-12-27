module Api
  module V1
    module Source
      class TrialFetchesController < Api::ApplicationController
        ATTRIBUTES = %w[id url finished_at item_count titles error].freeze

        def show
          render json: TrialFetch.find(params.expect(:id)).as_json(only: ATTRIBUTES)
        end

        def create
          trial_fetch = TrialFetch::Writer.call(params.permit(:fetch_method, :url, :search_query, :min_points))
          render json: trial_fetch.as_json(only: ATTRIBUTES), status: :accepted
        end
      end
    end
  end
end
