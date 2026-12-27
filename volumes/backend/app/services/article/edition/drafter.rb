class Article
  module Edition
    # LLM を1回呼んで紙面の話題の並びを受け取り、結果を llm_call に残す。
    class Drafter
      class FailedError < StandardError; end

      def self.call(...)
        new(...).call
      end

      def initialize(prompt, llm_call)
        @prompt = prompt
        @llm_call = llm_call
      end

      def call
        request.topics.tap { @llm_call.update!(finished_at: Time.current) }
      rescue Llm::Error, Layout::InvalidError => e
        fail_call(e.message)
        raise FailedError, e.message
      rescue StandardError
        fail_call("想定外のエラーで組めませんでした")
        raise
      end

      private

      def request
        response = Llm::Client.new(**@prompt.to_h).call
        @llm_call.assign_attributes(response.to_h.except(:output))
        Layout.new(response.output, candidate_ids: @prompt.article_ids)
      end

      def fail_call(error)
        Rails.logger.warn("紙面を組めませんでした: #{error}")
        @llm_call.update!(error:, finished_at: Time.current)
      end
    end
  end
end
