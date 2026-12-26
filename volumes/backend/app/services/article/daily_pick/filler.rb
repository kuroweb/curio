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

        article_ids = Selector.call(@date, positions.size)
        Article.transaction { insert(article_ids & lock_articles(article_ids), positions) }
      end

      private

      # 選んだ直後に、情報源と一緒に消された記事は除かれる。
      def lock_articles(ids)
        Article.where(id: ids).in_lock_order.lock("FOR KEY SHARE").pluck(:id)
      end

      def insert(article_ids, positions)
        rows = article_ids.zip(positions).map { |article_id, position| { picked_on: @date, article_id:, position: } }
        ::DailyPick.insert_all(rows) if rows.any? # rubocop:disable Rails/SkipsModelValidations -- 重なった行を1文で無視する
      end
    end
  end
end
