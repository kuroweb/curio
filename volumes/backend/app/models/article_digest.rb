class ArticleDigest < ApplicationRecord
  belongs_to :article

  enum :kind, Article::Kind::KEYS.index_by(&:itself), instance_methods: false, scopes: false
end
