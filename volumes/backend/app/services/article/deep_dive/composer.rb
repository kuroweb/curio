class Article
  module DeepDive
    # 何度動いても、1つの話題につき1回だけ LLM を呼ぶ。
    class Composer
      # 本文がこれより短い話題では、要約の言い換えしか書けない。
      MIN_TOTAL_BODY_LENGTH = 1000
      RECOMPOSED_DAILY_LIMIT = 5

      class TopicRemovedError < StandardError; end

      def self.call(...)
        new(...).call
      end

      def initialize(topic, recomposed: false)
        @topic = topic
        @purpose = recomposed ? "recomposed_topic_deep_dive" : "topic_deep_dive"
      end

      def call
        articles = @topic.articles.preload(:content, entries: :source)
                         .select { |article| article.content&.longest_body }
        return if articles.sum { |article| article.content.longest_body.length } < MIN_TOTAL_BODY_LENGTH

        prompt = Prompt.new(articles)
        llm_call = start_call(prompt.version)
        record(llm_call) { compose(prompt, llm_call) } if llm_call
      end

      private

      def start_call(prompt_version)
        @topic.with_lock do
          next if @topic.llm_call || exhausted?

          @topic.create_llm_call!(purpose: @purpose, model: Llm::Client::MODEL, prompt_version:)
        end
      end

      # 朝の紙面の話題は、1つの話題につき1回だけなので、1日の回数を数えない。
      def exhausted?
        @purpose == "recomposed_topic_deep_dive" &&
          LlmCall.today.where(purpose: @purpose).count >= RECOMPOSED_DAILY_LIMIT
      end

      def compose(prompt, llm_call)
        response = Llm::Client.new(**prompt.to_h).call
        llm_call.assign_attributes(response.to_h.except(:output))
        draft = Draft.new(response.output, article_ids: prompt.article_ids)
        save(draft)
      end

      def save(draft)
        EditionTopic.transaction do
          kept = EditionTopic.lock("FOR KEY SHARE").find_by(id: @topic.id)
          raise TopicRemovedError, "書いている間に、紙面の組み直しで話題が消えました" unless kept

          kept.create_deep_dive!(draft.to_h)
        end
      end

      def record(llm_call)
        yield
        llm_call.update!(finished_at: Time.current)
      rescue Llm::Error, Draft::InvalidError, TopicRemovedError => e
        fail_call(llm_call, e.message)
      rescue StandardError
        fail_call(llm_call, "想定外のエラーで書けませんでした")
        raise
      end

      def fail_call(llm_call, error)
        Rails.logger.warn("話題の深掘りを書けませんでした（edition_topic_id: #{@topic.id}）: #{error}")
        llm_call.update!(error:, finished_at: Time.current)
      end
    end
  end
end
