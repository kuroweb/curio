module Api
  module V1
    module Source
      class TrialFetchesController < Api::ApplicationController
        ATTRIBUTES = %w[id url finished_at item_count titles error].freeze

        def show
          render json: TrialFetch.find(params.expect(:id)).as_json(only: ATTRIBUTES)
        end

        def create
          trial_fetch = TrialFetch::Writer.call(trial_fetch_params)
          render json: trial_fetch.as_json(only: ATTRIBUTES), status: :accepted
        end

        private

        def trial_fetch_params
          params.permit(:fetch_method, :url, :link_selector, :search_query, :search_attribute, :min_points)
        end
      end
    end
  end
end
