class Article
  module DailyPick
    class Filler
      SIZE = 20

      def self.call(...)
        new(...).call
      end

      def initialize
        @date = ::DailyPick.today
      end

      # 同時に動いても、同じ順番と同じ記事は一意制約で1つになり、SIZE を超えない。
      def call
        positions = (1..SIZE).to_a - ::DailyPick.where(picked_on: @date).pluck(:position)
        return if positions.empty?

        rows = Selector.call(@date, positions.size).zip(positions).map do |article_id, position|
          { picked_on: @date, article_id:, position: }
        end
        ::DailyPick.insert_all(rows) if rows.any? # rubocop:disable Rails/SkipsModelValidations -- 重なった行を1文で無視する
      end
    end
  end
end
