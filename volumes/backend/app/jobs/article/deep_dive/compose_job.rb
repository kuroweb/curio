class Article
  module DeepDive
    # 1つの話題につき1回しか LLM を呼ばないので、再試行しない。
    class ComposeJob < ApplicationJob
      queue_as :llm
      # Claude Code を同時に何本も起動すると、worker のメモリが足りなくなる。
      limits_concurrency key: "DeepDive", duration: 10.minutes

      def perform(edition_topic_id)
        Composer.call(EditionTopic.find(edition_topic_id))
      end
    end
  end
end
