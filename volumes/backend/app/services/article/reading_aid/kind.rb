class Article
  module ReadingAid
    # 日本語訳と詳しい要点で違うところ。
    class Kind
      attr_reader :name, :daily_limit, :prompt_class

      def self.fetch(name)
        ALL.fetch(name)
      end

      def initialize(name, daily_limit:, prompt_class:)
        @name = name
        @daily_limit = daily_limit
        @prompt_class = prompt_class
      end

      def available?(body)
        body.present? && prompt_class.available?(body)
      end

      def purpose
        "article_#{name}"
      end

      def remaining_count
        [daily_limit - LlmCall.today.where(purpose:).count, 0].max
      end

      def exhausted_message
        "1日#{daily_limit}回までです。明日また試してください"
      end

      ALL = [new("translation", daily_limit: 20, prompt_class: Translation::Prompt),
             new("detailed_digest", daily_limit: 30, prompt_class: DetailedDigest::Prompt)].index_by(&:name).freeze
      private_constant :ALL
    end
  end
end
