module Api
  module V1
    module Article
      class TabsController < Api::ApplicationController
        def show
          render json: tabs_json
        end

        def update
          ::Article::Tab::Writer.call(tabs_params)
          render json: tabs_json
        end

        private

        # permit は、形の違う値を黙って捨てるので、捨てたまま渡すと、いまあるタブを消してしまう。
        def tabs_params
          permitted = params.permit(tabs: [:id, :name, { field_ids: [], source_ids: [] }])
          permitted[:tabs] if permitted.to_h[:tabs] == params.to_unsafe_h[:tabs]
        end

        def tabs_json
          tabs = ArticleTab.order(:position).preload(:fields, :sources)
          item = { only: %w[id name] }
          { tabs: tabs.as_json(**item, include: { fields: item, sources: item }) }
        end
      end
    end
  end
end
