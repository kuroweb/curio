class ArticleSocialCount < ApplicationRecord
  REFRESH_PERIOD = 7.days

  belongs_to :article

  enum :kind, { zenn_like: "zenn_like", qiita_like: "qiita_like", hatena_bookmark: "hatena_bookmark",
                hacker_news_point: "hacker_news_point" }, instance_methods: false, scopes: false

  scope :due, lambda {
    articles = Article.where(first_seen_at: REFRESH_PERIOD.ago..).in_enabled_source
    where(next_fetch_at: ..Time.current, article_id: articles.select(:id))
  }
end
