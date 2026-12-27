class Article
  module Edition
    class CandidateSelector
      SIZE = 60
      PERIOD = 24.hours
      # 初めての取得で見つけた記事は、いつから載っていたか分からない。
      FOUND_LATER = <<~SQL.squish.freeze
        entries.first_seen_at >
          (SELECT MIN(first_seen_at) FROM entries AS source_entries WHERE source_entries.source_id = entries.source_id)
      SQL

      Selection = Data.define(:articles, :omitted_ids)

      def self.call(...)
        new(...).call
      end

      def initialize(issued_on:, base_time:)
        @issued_on = issued_on
        @base_time = base_time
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
        used = EditionArticle.joins(:edition).where(editions: { issued_on: ...@issued_on })
        listed = Article.joins(entries: :source)
        posted(listed).or(trending(listed)).where.not(id: used.select(:article_id))
                      .select(:id, :posted_at, "ROW_NUMBER() OVER (#{order}) AS source_rank")
      end

      def posted(listed)
        listed.where(posted_at: period).where("articles.published_at IS NOT NULL OR #{FOUND_LATER}")
      end

      # トレンドには、公開から24時間を過ぎてから載る記事が多い。
      def trending(listed)
        listed.where(sources: { trending: true }, entries: { first_seen_at: period }).where(FOUND_LATER)
      end

      def period
        (@base_time - PERIOD)..@base_time
      end
    end
  end
end
