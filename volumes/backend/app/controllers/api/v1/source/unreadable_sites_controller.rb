module Api
  module V1
    module Source
      class UnreadableSitesController < Api::ApplicationController
        def index
          render json: { unreadable_sites: ::Article::Aggregation::UnreadableSites.call }
        end
      end
    end
  end
end
