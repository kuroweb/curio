module Api
  module V1
    module Article
      class EditionFieldSettingController < Api::ApplicationController
        def show
          render json: setting_json
        end

        def update
          ::Article::EditionFieldSetting::Writer.call(params.permit(:fields)[:fields])
          render json: setting_json
        end

        private

        def setting_json
          { fields: EditionFieldSetting.fields, default_fields: EditionFieldSetting.default_fields }
        end
      end
    end
  end
end
