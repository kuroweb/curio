module Api
  module V1
    module Article
      class ManagedFieldsController < Api::ApplicationController
        def index
          render json: { fields: ::Article::Aggregation::ManagedFields.call }
        end

        def update
          ::Article::FieldManagement::Renamer.call(field, params.permit(:name)[:name])
          head :no_content
        end

        def merge
          ::Article::FieldManagement::Merger.call(field, into: ::Field.find(params.expect(:into_id)))
          head :no_content
        end

        private

        def field
          ::Field.find(params.expect(:id))
        end
      end
    end
  end
end
