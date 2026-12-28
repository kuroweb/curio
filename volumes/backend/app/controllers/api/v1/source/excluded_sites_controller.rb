module Api
  module V1
    module Source
      class ExcludedSitesController < Api::ApplicationController
        ATTRIBUTES = %w[id domain].freeze

        def index
          render json: { excluded_sites: ExcludedSite.order(:domain).as_json(only: ATTRIBUTES) }
        end

        def create
          excluded_site = ExcludedSite::Writer.call(params.permit(:domain)[:domain])
          render json: excluded_site.as_json(only: ATTRIBUTES), status: :created
        end

        def destroy
          ExcludedSite::Remover.call(ExcludedSite.find(params.expect(:id)))
          head :no_content
        end

        def deletion_preview
          render json: ExcludedSite::Aggregation::DeletionPreview.call(params.permit(:domain)[:domain])
        end
      end
    end
  end
end
