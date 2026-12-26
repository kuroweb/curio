class CreateSources < ActiveRecord::Migration[8.1]
  def change
    create_table :sources, comment: "記事を集める情報源" do |t|
      t.string :name, null: false
      t.text :url, null: false
      t.string :fetch_method, null: false, default: "rss", comment: "取得方法。rss は RSS と Atom の両方"
      t.integer :fetch_interval_minutes, comment: "固定した取得間隔（分）。NULL は投稿頻度から自動で決める"
      t.boolean :enabled, null: false, default: true, comment: "false は休止中"
      t.datetime :next_fetch_at, null: false
      t.datetime :fetch_queued_at, comment: "終わっていない取得のジョブが動く予定の時刻。NULL は待っている取得がない"
      t.datetime :last_succeeded_at, comment: "いまの URL で最後に取得に成功した時刻。変更がなかった取得も含む"
      t.integer :item_count, comment: "最後に読み取れた件数。NULL は、いまの URL で読み取れたことがない"
      t.integer :new_item_count, comment: "最後に成功した取得での新着の件数"
      t.boolean :all_items_new, null: false, default: false, comment: "最後に成功した取得が全件新着で、取りこぼした疑いがあるか"
      t.integer :failure_count, null: false, default: 0, comment: "連続で失敗した回数"
      t.integer :empty_count, null: false, default: 0, comment: "0件が連続した回数"
      t.text :last_error, comment: "最後の取得が失敗した理由。NULL は失敗していない"
      t.text :etag, comment: "相手サイトが最後に返した ETag"
      t.text :last_modified, comment: "相手サイトが最後に返した Last-Modified の値そのまま"
      t.string :content_digest, comment: "最後に読み取れた応答の本文の SHA-256（16進）"
      t.timestamps

      t.index :url, unique: true
      t.index :next_fetch_at, where: "enabled"
    end
  end
end
