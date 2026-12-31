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

        # permit は、配列の中のハッシュでない要素を黙って捨てるので、そのまま渡すと、いまあるタブを消してしまう。
        def tabs_params
          tabs = params.permit(tabs: [:id, :name, { field_ids: [], source_ids: [] }])[:tabs]
          tabs if tabs&.size == params[:tabs]&.size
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
