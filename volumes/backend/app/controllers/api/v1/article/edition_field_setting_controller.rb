module Api
  module V1
    module Article
      class EditionFieldSettingController < Api::ApplicationController
        def show
          render json: setting_json
        end

        def update
          ::Article::EditionFieldSetting::Writer.call(params.permit(names: [])[:names])
          render json: setting_json
        end

        private

        def setting_json
          { names: EditionFieldSetting.names }
        end
      end
    end
  end
end
