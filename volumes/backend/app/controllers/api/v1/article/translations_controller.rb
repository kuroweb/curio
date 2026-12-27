module Api
  module V1
    module Article
      class TranslationsController < Api::ApplicationController
        include ReadingAidActions

        private

        def kind
          ::Article::ReadingAid::Kind.fetch("translation")
        end

        def content_json(content)
          { body: content["body"] }
        end
      end
    end
  end
end
