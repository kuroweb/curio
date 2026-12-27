class ArticleContent < ApplicationRecord
  belongs_to :article

  def longest_body
    [body, page_body].compact.max_by(&:length)
  end
end
