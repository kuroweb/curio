module Api
  module V1
    module Article
      class ThumbnailsController < Api::ApplicationController
        def show
          thumbnail = ArticleThumbnail.distinctive.find_by!(article_id: params.expect(:article_id))
          expires_in 1.day
          send_data thumbnail.image, type: "image/webp", disposition: "inline"
        end
      end
    end
  end
end
