class Article
  module Crawling
    # 1件ずつの失敗は異常と限らないが、同じ情報源で続くときは、curio の不具合か、相手サイトの変更のことがある。
    class FailureReporter
      LIMIT = 10

      def self.call(...)
        new(...).call
      end

      def initialize(source)
        @source = source
      end

      def call
        errors = latest_errors
        return if errors.size < LIMIT || errors.any?(&:nil?)

        Rails.logger.warn("情報源「#{@source.name}」（source_id: #{@source.id}）で、記事のページかサムネイルを、" \
                          "#{LIMIT}件続けて取れませんでした: #{errors.first}")
      end

      private

      # 失敗の理由がなく、次の予定もない記事は、取り終えている。
      def latest_errors
        tried = ArticlePreview.where.not(last_error: nil).or(ArticlePreview.where(next_fetch_at: nil))
        tried.where(article_id: @source.entries.select(:article_id))
             .order(updated_at: :desc, id: :desc).limit(LIMIT).pluck(:last_error)
      end
    end
  end
end
