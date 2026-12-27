module Api
  module V1
    module Article
      class FieldsController < Api::ApplicationController
        def index
          render json: { fields: ::Field.active.order(:normalized_name).as_json(only: %w[id name]) }
        end
      end
    end
  end
end
