class Article
  module EditionRecomposition
    # 組めたときだけ、その日の紙面を置き換える。
    class Runner
      DAILY_LIMIT = 5
      EXHAUSTED = "組み直しは1日#{DAILY_LIMIT}回までです。明日また試してください".freeze

      class UnavailableError < StandardError; end

      def self.call(...)
        new(...).call
      end

      def self.remaining_count
        [DAILY_LIMIT - LlmCall.today.where(purpose: "edition_recomposition").count, 0].max
      end

      def initialize(recomposition)
        @recomposition = recomposition
      end

      def call
        compose if start
      rescue UnavailableError, Edition::Drafter::FailedError => e
        finish(error: e.message)
      rescue StandardError
        finish(error: "想定外のエラーで組めませんでした")
        raise
      end

      private

      def start
        @recomposition.with_lock do
          next if @recomposition.started_at || @recomposition.finished_at || @recomposition.interrupted?

          @recomposition.update!(started_at: Time.current)
        end
      end

      def compose
        raise UnavailableError, "Claude のトークンが設定されていません" unless Llm::Client.configured?

        selection = select_candidates
        raise UnavailableError, "候補の記事がありません" if selection.articles.empty?

        prompt = Edition::Prompt.new(selection.articles)
        publish(selection, Edition::Drafter.call(prompt, start_call(prompt.version)))
      end

      def select_candidates
        issued_on = @recomposition.issued_on
        Edition::CandidateSelector.call(issued_on:, base_time: ::Edition.opening_time(issued_on))
      end

      # 日付をまたいで待つことがあるので、呼ぶ直前にも数える。
      def start_call(prompt_version)
        raise UnavailableError, EXHAUSTED if self.class.remaining_count.zero?

        LlmCall.create!(purpose: "edition_recomposition", model: Llm::Client::MODEL, prompt_version:)
      end

      def publish(selection, topics)
        ::Edition.transaction do
          edition = ::Edition.create_with(status: :composing).find_or_create_by!(issued_on: @recomposition.issued_on)
          Edition::Publisher.call(edition, selection, topics:, replace: true)
          finish
        end
      end

      def finish(error: nil)
        @recomposition.update!(error:, finished_at: Time.current)
      end
    end
  end
end
