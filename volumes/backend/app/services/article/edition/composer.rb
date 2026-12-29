class Article
  module Edition
    # 何度動いても、1日に1つの紙面だけを組む。
    class Composer
      MAX_ATTEMPTS = 3
      # 途中で止まった呼び出しを待つ時間。Llm::Client::TIMEOUT より長くする。
      CALL_LEASE = 10.minutes

      def self.call(...)
        new(...).call
      end

      def call
        # 日付が変わる前に積まれたジョブが遅れて動くと、次の日の紙面を夜中に組んでしまう。
        return if Time.current < ::Edition.opening_time(::Edition.today)

        @edition = ::Edition.create_with(status: :composing).find_or_create_by!(issued_on: ::Edition.today)
        return if @edition.settled?
        return @edition.not_configured! unless Llm::Client.configured?

        selection = CandidateSelector.call(issued_on: @edition.issued_on, base_time: Time.current)
        selection.articles.empty? ? wait_for_candidates : compose(selection)
      end

      private

      # 候補を選ぶ間に別のジョブが組み終えることがあるので、ロックして確かめる。
      def wait_for_candidates
        @edition.with_lock { @edition.no_candidates! unless @edition.settled? || calling? }
      end

      def compose(selection)
        prompt = Prompt.new(selection.articles)
        llm_call = start_call(prompt.version)
        return unless llm_call

        topics = draft(prompt, llm_call)
        Publisher.call(@edition, selection, topics:) if topics
      end

      # 同時に2つのジョブが動いても、二重に呼ばない。
      def start_call(prompt_version)
        @edition.with_lock do
          next if @edition.settled? || calling? || recomposing?
          next give_up if exhausted?

          @edition.composing!
          @edition.llm_calls.create!(model: Llm::Client::MODEL, prompt_version:)
        end
      end

      def calling?
        @edition.llm_calls.exists?(finished_at: nil, created_at: CALL_LEASE.ago..)
      end

      def recomposing?
        ::EditionRecomposition.active.exists?(issued_on: @edition.issued_on)
      end

      def exhausted?
        @edition.llm_calls.count >= MAX_ATTEMPTS
      end

      def give_up
        Rails.logger.error("#{@edition.issued_on} の紙面をあきらめました: #{MAX_ATTEMPTS}回とも失敗しました")
        @edition.failed!
        nil
      end

      def draft(prompt, llm_call)
        Drafter.call(prompt, llm_call)
      rescue Drafter::FailedError
        give_up_if_exhausted
        nil
      rescue StandardError
        give_up_if_exhausted
        raise
      end

      def give_up_if_exhausted
        @edition.with_lock { give_up if exhausted? && !@edition.settled? && !calling? }
      end
    end
  end
end
