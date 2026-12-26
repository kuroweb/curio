class RemoveOriginalDigestFromArticleThumbnails < ActiveRecord::Migration[8.1]
  def change
    remove_index :article_thumbnails, :original_digest
    remove_column :article_thumbnails, :original_digest, :string,
                  null: false, default: "", comment: "縮小する前の画像の SHA-256（16進）。空文字は記録していない"
  end
end
