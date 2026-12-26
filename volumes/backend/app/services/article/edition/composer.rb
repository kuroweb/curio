class Article
  module Edition
    # 何度動いても、1日に1つの紙面だけを組む。
    class Composer
      OPENING_HOUR = 6
      MAX_ATTEMPTS = 3
      # 途中で止まった呼び出しを待つ時間。API の応答を待つ時間より長くする。
      CALL_LEASE = 10.minutes

      def self.call(...)
        new(...).call
      end

      def call
        # 日付が変わる前に積まれたジョブが遅れて動くと、次の日の紙面を夜中に組んでしまう。
        return if Time.current.in_time_zone(::DailyPick::TIME_ZONE).hour < OPENING_HOUR

        @edition = ::Edition.create_with(status: :composing).find_or_create_by!(issued_on: ::DailyPick.today)
        return if @edition.settled?
        return change_status(:not_configured) unless Llm::Client.configured? && Llm::DailyLimit.usd

        compose(CandidateSelector.call)
      end

      private

      def compose(selection)
        return Publisher.call(@edition, selection) if selection.articles.empty?

        prompt = Prompt.new(selection.articles)
        client = Llm::Client.new(**prompt.to_h)
        llm_call = reserve(client.max_cost_usd, prompt.version)
        return unless llm_call

        layout = record(llm_call) { request(client, llm_call, selection) }
        Publisher.call(@edition, selection, topics: layout.topics) if layout
      end

      def reserve(reserved_usd, prompt_version)
        @edition.with_lock do
          next if @edition.settled? || calling?
          next change_status(:failed) if exhausted?
          next change_status(:limit_reached) if spent_usd + reserved_usd > Llm::DailyLimit.usd

          @edition.composing!
          @edition.llm_calls.create!(model: Llm::Client::MODEL, prompt_version:, reserved_usd:)
        end
      end

      def calling?
        @edition.llm_calls.exists?(finished_at: nil, created_at: CALL_LEASE.ago..)
      end

      def exhausted?
        @edition.llm_calls.count >= MAX_ATTEMPTS
      end

      def spent_usd
        @edition.llm_calls.sum("COALESCE(cost_usd, reserved_usd)")
      end

      def change_status(status)
        @edition.update!(status:)
        nil
      end

      def request(client, llm_call, selection)
        response = client.call
        llm_call.assign_attributes(cost_usd: response.cost_usd, input_tokens: response.input_tokens,
                                   output_tokens: response.output_tokens)
        stop_reason = response.stop_reason
        raise Layout::InvalidError, "出力が途中で終わりました（#{stop_reason}）" if stop_reason != "end_turn"

        Layout.new(response.text, candidate_ids: selection.articles.map(&:id))
      end

      def record(llm_call)
        yield.tap { llm_call.update!(finished_at: Time.current) }
      rescue Llm::Error, Layout::InvalidError => e
        llm_call.cost_usd = 0 if e.is_a?(Llm::Error) && !e.billed?
        fail_call(llm_call, e.message)
      rescue StandardError
        fail_call(llm_call, "想定外のエラーで組めませんでした")
        raise
      end

      def fail_call(llm_call, error)
        Rails.logger.warn("紙面を組めませんでした: #{error}")
        llm_call.update!(error:, finished_at: Time.current)
        @edition.with_lock { change_status(:failed) if exhausted? && !@edition.settled? && !calling? }
        nil
      end
    end
  end
end
