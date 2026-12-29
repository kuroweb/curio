module Api
  module V1
    module Article
      class ManagedFieldsController < Api::ApplicationController
        def index
          render json: { fields: ::Article::Aggregation::ManagedFields.call }
        end

        def create
          field = ::Article::FieldManagement::Writer.call(::Field.new, params.permit(:name))
          render json: field_json(field), status: :created
        end

        def update
          field = ::Field.find(params.expect(:id))
          render json: field_json(::Article::FieldManagement::Writer.call(field, params.permit(:name, :excluded)))
        end

        private

        def field_json(field)
          field.as_json(only: %w[id name])
        end
      end
    end
  end
end
