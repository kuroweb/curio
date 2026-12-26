class ArticleThumbnail < ApplicationRecord
  belongs_to :article

  # 同じ情報源のほかの記事と同じ画像は、ロゴなどの使い回しとみなして除く。
  scope :distinctive, lambda {
    where(<<~SQL.squish)
      NOT EXISTS (
        SELECT 1
        FROM article_thumbnails others
        JOIN entries other_entries ON other_entries.article_id = others.article_id
        JOIN entries own_entries ON own_entries.source_id = other_entries.source_id
        WHERE others.original_digest = article_thumbnails.original_digest
          AND others.article_id <> article_thumbnails.article_id
          AND own_entries.article_id = article_thumbnails.article_id
      )
    SQL
  }
end
