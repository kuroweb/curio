module Api
  module V1
    module Source
      class OpmlImportsController < Api::ApplicationController
        def create
          render json: ::Source::Opml::Importer.call(params.permit(:opml)[:opml])
        end
      end
    end
  end
end
