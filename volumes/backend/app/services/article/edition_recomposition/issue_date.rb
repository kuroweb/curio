class Article
  module EditionRecomposition
    # 手動で組める紙面の日付かを確かめる。
    class IssueDate
      FORMAT = /\A\d{4}-\d{2}-\d{2}\z/

      def self.call(...)
        new(...).call
      end

      def initialize(value)
        @value = value.to_s
      end

      def call
        date = parse
        raise ArgumentError, "今日より後の日付は指定できません" if date > ::Edition.today
        return date unless Time.current < ::Edition.opening_time(date)

        raise ArgumentError, "今日の紙面は、朝#{::Edition::OPENING_HOUR}時を過ぎてから組めます"
      end

      private

      def parse
        raise ArgumentError unless FORMAT.match?(@value)

        Date.iso8601(@value)
      rescue ArgumentError
        raise ArgumentError, "日付の指定が正しくありません"
      end
    end
  end
end
