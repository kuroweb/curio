module Api
  module V1
    module Article
      class FieldExclusionsController < Api::ApplicationController
        def update
          write(excluded: true)
        end

        def destroy
          write(excluded: false)
        end

        private

        def write(excluded:)
          ::Article::FieldManagement::ExclusionWriter.call(::Field.find(params.expect(:managed_field_id)), excluded:)
          head :no_content
        end
      end
    end
  end
end
