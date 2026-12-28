class ArticleImage < ApplicationRecord
  belongs_to :article

  scope :due, -> { where(next_fetch_at: ..Time.current).where(article_id: Article.fetchable.select(:id)) }
  scope :measured, -> { where.not(width: nil) }
end
