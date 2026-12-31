module Api
  module V1
    module Article
      class TabsController < Api::ApplicationController
        def show
          render json: tabs_json
        end

        def update
          ::Article::Tab::Writer.call(params.permit(tabs: [:id, :name, { field_ids: [], source_ids: [] }])[:tabs])
          render json: tabs_json
        end

        private

        def tabs_json
          tabs = ArticleTab.order(:position).preload(:fields, :sources)
          item = { only: %w[id name] }
          { tabs: tabs.as_json(**item, include: { fields: item, sources: item }) }
        end
      end
    end
  end
end
