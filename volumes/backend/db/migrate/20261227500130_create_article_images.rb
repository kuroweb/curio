class CreateArticleImages < ActiveRecord::Migration[8.1]
  def change
    create_table :article_images, comment: "本文の画像のうち、元のページに大きさが書かれていないものと、調べた大きさ" do |t|
      t.references :article, null: false, foreign_key: { on_delete: :cascade }, index: false, comment: "本文にこの画像がある記事"
      t.text :url, null: false, comment: "本文の HTML に書いてある画像の URL"
      t.integer :width, comment: "画像の幅（ピクセル）。NULL は、調べていないか、分からなかった"
      t.integer :height, comment: "画像の高さ（ピクセル）。NULL は、調べていないか、分からなかった"
      t.datetime :next_fetch_at, comment: "次に大きさを調べに行く時刻。NULL は調べに行く予定がない"
      t.integer :attempt_count, null: false, default: 0, comment: "調べに行った回数"
      t.text :last_error, comment: "最後に調べられなかった理由。NULL は失敗していない"
      t.timestamps
      # 長い URL は、そのままではインデックスの上限を超える。
      t.index "article_id, md5(url)", unique: true, name: "index_article_images_on_article_id_and_url"
      t.index :next_fetch_at
    end
  end
end
