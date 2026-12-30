class ArticleDigest < ApplicationRecord
  # 行を作るときに kind を書くと、次のリリースで列を消した直後に、動いているこの版が失敗する。
  self.ignored_columns += ["kind"]

  belongs_to :article
end
