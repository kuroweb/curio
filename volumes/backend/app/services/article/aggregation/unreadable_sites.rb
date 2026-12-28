class Article
  module Aggregation
    # 除外したサイトの記事は、登録のときに消えるので、ここには出ない。
    class UnreadableSites
      DOMAIN = "regexp_replace(#{HOST}, '^www[.]', '')".freeze

      def self.call(...)
        new(...).call
      end

      def call
        counts = Article.joins(:preview).merge(ArticlePreview.page_unreadable).group(Arel.sql(DOMAIN)).count
        counts.sort_by { |domain, count| [-count, domain] }
              .map { |domain, count| { domain:, article_count: count } }
      end
    end
  end
end
