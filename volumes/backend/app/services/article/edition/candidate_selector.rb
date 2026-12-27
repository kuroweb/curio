class Article
  module Edition
    class CandidateSelector
      SIZE = 60
      LOOKBACK_DAYS = 3
      # 初めての取得で見つけた公開日時のない記事は、過去の記事かもしれない。
      DATED_OR_FOUND_LATER = <<~SQL.squish.freeze
        articles.published_at IS NOT NULL OR entries.first_seen_at >
          (SELECT MIN(first_seen_at) FROM entries AS source_entries WHERE source_entries.source_id = entries.source_id)
      SQL

      Selection = Data.define(:articles, :omitted_ids)

      def self.call(...)
        new(...).call
      end

      def initialize(edition)
        @edition = edition
      end

      # 多すぎる日は、1つの情報源で埋まらないよう、情報源ごとに新しいものから順番に取る。
      def call
        ids = ranked_ids
        articles = Article.where(id: ids.first(SIZE)).order(:posted_at, :id)
                          .preload(:content, :preview, entries: :source)
        Selection.new(articles: articles.to_a, omitted_ids: ids.drop(SIZE))
      end

      private

      def ranked_ids
        ranked.sort_by { |article| [article.source_rank, -article.posted_at.to_f, -article.id] }.map(&:id).uniq
      end

      def ranked
        order = "PARTITION BY entries.source_id ORDER BY articles.posted_at DESC, articles.id DESC"
        Article.where(posted_at: since..).where.not(id: EditionArticle.select(:article_id))
               .where.not(id: Entry.where(published_at: ...since).select(:article_id))
               .joins(:entries).where(DATED_OR_FOUND_LATER)
               .select(:id, :posted_at, "ROW_NUMBER() OVER (#{order}) AS source_rank")
      end

      # 前の紙面のあとに届いた前日の記事を載せそこねないよう、組んだ時刻ではなく、その日の0時から選ぶ。
      def since
        previous = @edition.previous_issued_on || (@edition.issued_on - 1)
        [previous, @edition.issued_on - LOOKBACK_DAYS].max.in_time_zone(::Edition::TIME_ZONE)
      end
    end
  end
end
