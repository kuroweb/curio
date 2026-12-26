class Article
  module DailyPick
    class Selector
      MAX_AGE = 7.days

      def self.call(...)
        new(...).call
      end

      def initialize(date, limit)
        @date = date
        @limit = limit
      end

      # 情報源ごとに何件目かを先に比べ、1つの情報源で埋まらないようにする。
      def call
        candidates = Source.ids.flat_map { |source_id| rank(source_id) }
        candidates.sort_by { |rank, article| [rank, -article.posted_at.to_f, -article.id] }
                  .map { |_, article| article.id }.uniq.first(@limit)
      end

      private

      def rank(source_id)
        articles = Article.unread.in_source(source_id).where(posted_at: MAX_AGE.ago..).where.not(id: picked_ids)
        articles.newest_first.limit(@limit).select(:id, :posted_at).each_with_index.map do |article, index|
          [picked_counts.fetch(source_id, 0) + index, article]
        end
      end

      def picked_ids
        @picked_ids ||= ::DailyPick.where(picked_on: @date).pluck(:article_id)
      end

      def picked_counts
        @picked_counts ||= Entry.where(article_id: picked_ids).group(:source_id).count
      end
    end
  end
end
