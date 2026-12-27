class Article
  module Edition
    # 何度動いても、1日に1つの紙面だけを組む。
    class Composer
      OPENING_HOUR = 6
      MAX_ATTEMPTS = 3
      # 途中で止まった呼び出しを待つ時間。Llm::Client::TIMEOUT より長くする。
      CALL_LEASE = 10.minutes

      def self.call(...)
        new(...).call
      end

      def call
        # 日付が変わる前に積まれたジョブが遅れて動くと、次の日の紙面を夜中に組んでしまう。
        return if Time.current.in_time_zone(::Edition::TIME_ZONE).hour < OPENING_HOUR

        @edition = ::Edition.create_with(status: :composing).find_or_create_by!(issued_on: ::Edition.today)
        return if @edition.settled?
        return @edition.not_configured! unless Llm::Client.configured?

        compose(CandidateSelector.call(@edition))
      end

      private

      def compose(selection)
        return Publisher.call(@edition, selection) if selection.articles.empty?

        prompt = Prompt.new(selection.articles)
        llm_call = start_call(prompt.version)
        return unless llm_call

        layout = record(llm_call) { request(prompt, llm_call, selection) }
        Publisher.call(@edition, selection, topics: layout.topics) if layout
      end

      # 同時に2つのジョブが動いても、二重に呼ばない。
      def start_call(prompt_version)
        @edition.with_lock do
          next if @edition.settled? || calling?
          next give_up if exhausted?

          @edition.composing!
          @edition.llm_calls.create!(model: Llm::Client::MODEL, prompt_version:)
        end
      end

      def calling?
        @edition.llm_calls.exists?(finished_at: nil, created_at: CALL_LEASE.ago..)
      end

      def exhausted?
        @edition.llm_calls.count >= MAX_ATTEMPTS
      end

      def give_up
        Rails.logger.error("#{@edition.issued_on} の紙面をあきらめました: #{MAX_ATTEMPTS}回とも失敗しました")
        @edition.failed!
        nil
      end

      def request(prompt, llm_call, selection)
        response = Llm::Client.new(**prompt.to_h).call
        llm_call.assign_attributes(response.to_h.except(:output))
        Layout.new(response.output, candidate_ids: selection.articles.map(&:id))
      end

      def record(llm_call)
        yield.tap { llm_call.update!(finished_at: Time.current) }
      rescue Llm::Error, Layout::InvalidError => e
        fail_call(llm_call, e.message)
      rescue StandardError
        fail_call(llm_call, "想定外のエラーで組めませんでした")
        raise
      end

      def fail_call(llm_call, error)
        Rails.logger.warn("紙面を組めませんでした: #{error}")
        llm_call.update!(error:, finished_at: Time.current)
        @edition.with_lock { give_up if exhausted? && !@edition.settled? && !calling? }
        nil
      end
    end
  end
end
