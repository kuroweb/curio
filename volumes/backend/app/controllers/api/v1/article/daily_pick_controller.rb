module Api
  module V1
    module Article
      class DailyPickController < Api::ApplicationController
        include EditionJson

        def show
          date = DailyPick.today
          picks = DailyPick.where(picked_on: date).order(:position).preload(article: ARTICLE_ASSOCIATIONS)
          edition = Edition.find_by(issued_on: date)
          render json: { date:, articles: picks.map { |pick| article_json(pick.article) },
                         edition_status: edition&.status || "waiting",
                         edition: edition&.published? ? edition_json(edition) : nil }
        end
      end
    end
  end
end
