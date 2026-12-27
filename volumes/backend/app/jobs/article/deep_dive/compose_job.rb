class Article
  module DeepDive
    # 1つの話題につき1回しか LLM を呼ばないので、再試行しない。
    class ComposeJob < ApplicationJob
      queue_as :llm
      # Claude Code を同時に何本も起動すると、worker のメモリが足りなくなるので、ReadingAid::RunJob と合わせて1つにする。
      limits_concurrency key: "ArticleReading", group: "Llm", duration: 10.minutes
      # 紙面の組み直しで、話題が消えることがある。
      discard_on ActiveRecord::RecordNotFound

      def perform(edition_topic_id, recomposed: false)
        Composer.call(EditionTopic.find(edition_topic_id), recomposed:)
      end
    end
  end
end
