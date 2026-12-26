class ArticleContent < ApplicationRecord
  belongs_to :article

  validates :body, presence: true
end
