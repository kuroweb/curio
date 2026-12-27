module Api
  module V1
    module Article
      class DetailedDigestsController < Api::ApplicationController
        include ReadingAidActions

        private

        def kind
          ::Article::ReadingAid::Kind.fetch("detailed_digest")
        end

        def content_json(content)
          { points: content.fetch("points", []), novelty: content["novelty"], terms: content.fetch("terms", []) }
        end
      end
    end
  end
end
