class CreateArticleSocialCounts < ActiveRecord::Migration[8.1]
  def change
    create_table :article_social_counts, comment: "記事に相手のサービスで付いた、いいねやブックマークの数。種類ごとに1行" do |t|
      t.references :article, null: false, index: false, foreign_key: { on_delete: :cascade }, comment: "数が付いた記事"
      t.string :kind, null: false,
                      comment: "zenn_like は Zenn のいいね、qiita_like は Qiita のいいね、hatena_bookmark は、はてなブックマークの数、" \
                               "hacker_news_point は Hacker News のポイント"
      t.integer :count, comment: "最後に受け取った数。NULL は、まだ受け取っていない"
      t.datetime :counted_at, comment: "count を最後に受け取った日時。NULL は、まだ受け取っていない"
      t.datetime :next_fetch_at, comment: "次に数を取りに行く時刻。NULL は、取りに行く予定がないか、情報源の応答に数が入っている種類"
      t.text :last_error, comment: "最後に数を取れなかった理由。NULL は失敗していない"
      t.timestamps

      t.index %i[article_id kind], unique: true
      t.index :next_fetch_at
    end
  end
end
