module Api
  module V1
    module Article
      class DeepDivesController < Api::ApplicationController
        include ArticleJson
        include TopicJson

        def show
          edition = Edition.published.find_by!(issued_on: params.expect(:issued_on))
          topic = edition.topics.with_articles.preload(TOPIC_ASSOCIATIONS).find(params.expect(:topic_id))
          raise ActiveRecord::RecordNotFound unless topic.deep_dive

          render json: deep_dive_json(topic)
        end

        private

        # 情報源と一緒に消えた記事を指す番号と違いは返さない。
        def deep_dive_json(topic)
          deep_dive = topic.deep_dive
          ids = topic.edition_articles.map(&:article_id)
          sections = %w[what_happened what_changes who_is_affected].index_with do |name|
            deep_dive[name].map { |paragraph| paragraph.merge("article_ids" => ids & paragraph["article_ids"]) }
          end
          differences = deep_dive.differences.index_by { |difference| difference["article_id"] }.values_at(*ids).compact
          { topic: topic_json(topic), **sections, differences: }
        end
      end
    end
  end
end
