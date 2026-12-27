class Article
  module EditionRecomposition
    class Writer
      def self.call(...)
        new(...).call
      end

      def initialize(issued_on)
        @issued_on = issued_on
      end

      def call
        issued_on = IssueDate.call(@issued_on)
        raise ArgumentError, Runner::EXHAUSTED if Runner.remaining_count.zero?

        ::EditionRecomposition.transaction do
          finish_interrupted
          raise ArgumentError, "この日付の紙面は、いま組んでいます" if composing?(issued_on)

          ::EditionRecomposition.create!(issued_on:).tap { |recomposition| RunJob.perform_later(recomposition.id) }
        end
      end

      private

      def finish_interrupted
        ::EditionRecomposition.interrupted.find_each do |recomposition|
          recomposition.update!(error: recomposition.failure, finished_at: Time.current)
        end
      end

      # 朝の定期実行と重ならないよう、同じ行をロックして確かめる。
      def composing?(issued_on)
        return true if ::EditionRecomposition.active.exists?(issued_on:)

        edition = ::Edition.lock.find_by(issued_on:)
        edition.present? &&
          edition.llm_calls.exists?(finished_at: nil, created_at: Edition::Composer::CALL_LEASE.ago..)
      end
    end
  end
end
