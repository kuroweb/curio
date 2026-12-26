module Api
  module V1
    module Article
      class DailyPickController < Api::ApplicationController
        include ArticleJson

        def show
          date = DailyPick.today
          picks = DailyPick.where(picked_on: date).order(:position).preload(article: [:preview, :thumbnail,
                                                                                      { entries: :source }])
          render json: { date:, articles: picks.map { |pick| article_json(pick.article) } }
        end
      end
    end
  end
end
