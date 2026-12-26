class StopRecordingOriginalDigestOnArticleThumbnails < ActiveRecord::Migration[8.1]
  def change
    change_table_comment :article_thumbnails, from: "記事のサムネイル。使い回しの画像も、見分けるために残す", to: "記事のサムネイル"
    change_column_default :article_thumbnails, :original_digest, from: nil, to: ""
    change_column_comment :article_thumbnails, :original_digest,
                          from: "縮小する前の画像の SHA-256（16進）", to: "縮小する前の画像の SHA-256（16進）。空文字は記録していない"
  end
end
