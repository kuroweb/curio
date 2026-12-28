class Article
  module SocialCount
    # 情報源の応答にあった数を残し、記事ごとに取る数は、取りに行く予定を入れる。
    class Writer
      def self.call(...)
        new(...).call
      end

      def initialize(article, counts, counted_at:)
        @article = article
        @counts = counts
        @counted_at = counted_at
      end

      def call
        save_counts if @counts.any?
        plan_fetches if @article.first_seen_at >= ArticleSocialCount::REFRESH_PERIOD.ago
      end

      private

      def save_counts
        rows = @counts.map { |kind, count| { article_id: @article.id, kind:, count:, counted_at: @counted_at } }
        ArticleSocialCount.upsert_all(rows, unique_by: %i[article_id kind]) # rubocop:disable Rails/SkipsModelValidations -- 別の情報源と同時に保存しても1行にする
      end

      def plan_fetches
        now = Time.current
        rows = Endpoint.kinds_of(@article).map { |kind| { article_id: @article.id, kind:, next_fetch_at: now } }
        ArticleSocialCount.insert_all(rows, unique_by: %i[article_id kind]) if rows.any? # rubocop:disable Rails/SkipsModelValidations -- すでにある予定は変えない
      end
    end
  end
end
