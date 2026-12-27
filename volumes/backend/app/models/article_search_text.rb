class ArticleSearchText < ApplicationRecord
  belongs_to :article

  scope :containing, lambda { |words|
    words.reduce(all) { |texts, word| texts.where("article_search_texts.body LIKE ?", "%#{sanitize_sql_like(word)}%") }
  }
end
