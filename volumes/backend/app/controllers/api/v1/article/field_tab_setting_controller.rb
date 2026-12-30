module Api
  module V1
    module Article
      class FieldTabSettingController < Api::ApplicationController
        def show
          render json: setting_json
        end

        def update
          ::Article::FieldTabSetting::Writer.call(params.permit(field_ids: [])[:field_ids])
          render json: setting_json
        end

        private

        def setting_json
          { fields: ::Field.in_tabs.as_json(only: %w[id name]) }
        end
      end
    end
  end
end
