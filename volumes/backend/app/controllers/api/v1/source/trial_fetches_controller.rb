module Api
  module V1
    module Source
      class TrialFetchesController < Api::ApplicationController
        ATTRIBUTES = %w[id url finished_at item_count titles error].freeze

        def show
          render json: TrialFetch.find(params.expect(:id)).as_json(only: ATTRIBUTES)
        end

        def create
          attributes = params.permit(:fetch_method, :url, :link_selector, :search_query, :min_points)
          trial_fetch = TrialFetch::Writer.call(attributes)
          render json: trial_fetch.as_json(only: ATTRIBUTES), status: :accepted
        end
      end
    end
  end
end
