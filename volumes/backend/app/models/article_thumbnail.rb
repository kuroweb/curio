class ArticleThumbnail < ApplicationRecord
  # 列を消すマイグレーションは、この版が動いている間に適用される。
  self.ignored_columns += ["original_digest"]

  belongs_to :article
end
