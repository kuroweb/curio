class Article
  module ReadingAid
    # LLM を1回呼び、書いたものか、書けなかった理由を残す。
    class Runner
      class UnavailableError < StandardError; end

      def self.call(...)
        new(...).call
      end

      def initialize(aid)
        @aid = aid
        @kind = Kind.fetch(aid.kind)
        @content = aid.article.content
      end

      def call
        write if start
      rescue UnavailableError, Llm::Error, InvalidError => e
        fail_with(e.message)
      rescue StandardError
        fail_with("想定外のエラーで作れませんでした")
        raise
      end

      private

      # 順番を待つ間に、情報源の取得で本文が変わることがある。
      def start
        @aid.with_lock do
          next if @aid.started_at || @aid.finished_at || @aid.interrupted?

          @aid.update!(started_at: Time.current,
                       source_digest: ArticleReadingAid.digest_of(@content&.displayed_body))
        end
      end

      def write
        check_available
        prompt = @kind.prompt_class.new(@aid.article)
        start_call(prompt.version)
        response = Llm::Client.new(**prompt.to_h).call
        @llm_call.assign_attributes(response.to_h.except(:output))
        finish(content: prompt.draft(response.output).to_h)
      end

      def check_available
        raise UnavailableError, "Claude のトークンが設定されていません" unless Llm::Client.configured?
        raise UnavailableError, "この記事には作れません" unless @kind.available?(@content&.displayed_body)
      end

      # 日付をまたいで待つことがあるので、呼ぶ直前にも数える。
      def start_call(prompt_version)
        raise UnavailableError, @kind.exhausted_message if @kind.remaining_count.zero?

        @llm_call = LlmCall.create!(purpose: @kind.purpose, model: Llm::Client::MODEL, prompt_version:)
      end

      def fail_with(error)
        Rails.logger.warn("#{@kind.name} を作れませんでした（article_id: #{@aid.article_id}）: #{error}")
        finish(error:)
      end

      def finish(content: nil, error: nil)
        finished_at = Time.current
        @llm_call&.update!(error:, finished_at:)
        @aid.update!(content:, error:, finished_at:)
      end
    end
  end
end
