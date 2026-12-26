class CreateFetchRecords < ActiveRecord::Migration[8.1]
  def change
    create_table :fetch_results, comment: "取得した応答。同じ情報源の同じ本文は1行にまとめる" do |t|
      t.references :source, null: false, foreign_key: true, index: false
      t.text :url, null: false, comment: "リダイレクトをたどった後の URL"
      t.binary :body, null: false, comment: "圧縮を解いた応答の本文"
      t.string :content_digest, null: false, comment: "本文の SHA-256（16進）"
      t.jsonb :headers, null: false, default: {}, comment: "応答のヘッダー。名前は小文字。Set-Cookie は除く"
      t.datetime :fetched_at, null: false, comment: "この本文を最後に受け取った日時"
      t.timestamps

      t.index %i[source_id content_digest], unique: true
      t.index :fetched_at
    end

    create_table :fetch_histories, comment: "取得の1回ごとの結果" do |t|
      t.references :source, null: false, foreign_key: true
      t.string :result, null: false, comment: "changed は本文が変わった、unchanged は変わらなかった、failed は失敗した"
      t.integer :item_count, comment: "読み取れた件数。変わらなかったときは前回の件数。NULL は読み取れなかった"
      t.integer :new_item_count, comment: "新着の件数。NULL は読み取れなかった"
      t.boolean :all_items_new, null: false, default: false, comment: "全件が新着で、取りこぼした疑いがあるか"
      t.integer :duration_ms, null: false, comment: "取得の開始から保存の直前までの時間（ミリ秒）"
      t.text :error, comment: "失敗の理由。NULL は失敗していない"
      t.datetime :created_at, null: false
    end

    create_table :trial_fetches, comment: "情報源を登録する前の試し取得" do |t|
      t.text :url, null: false
      t.datetime :finished_at, comment: "NULL は終わっていない"
      t.integer :item_count, comment: "読み取れた件数。NULL は終わっていないか、失敗した"
      t.jsonb :titles, null: false, default: [], comment: "読み取れた記事の題名。先頭の一部だけを持つ"
      t.text :error, comment: "失敗の理由。NULL は失敗していない"
      t.timestamps

      t.index :created_at
    end
  end
end
