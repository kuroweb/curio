class CreateArticlePreviews < ActiveRecord::Migration[8.1]
  def change
    # 古い版の情報源の削除はこの2つの表を知らないので、記事と一緒に DB に消させる。
    create_table :article_previews, comment: "記事の冒頭の文章と、サムネイルを取るための状況" do |t|
      t.references :article, null: false, foreign_key: { on_delete: :cascade }, index: { unique: true },
                             comment: "冒頭の文章を出す記事"
      t.text :excerpt, comment: "冒頭の文章。HTML のタグを除いたテキスト。NULL は取れていない"
      t.text :image_url, comment: "RSS か記事のページが示した画像の URL。NULL は見つかっていない"
      t.datetime :page_read_at, comment: "記事のページを読み終えた日時。読み取れずにあきらめたときも入る。NULL は読み終えていない"
      t.datetime :next_fetch_at, comment: "次に記事のページか画像を取りに行く時刻。NULL は取りに行くものがない"
      t.integer :attempt_count, null: false, default: 0, comment: "いま取りに行っている記事のページか画像を試した回数"
      t.text :last_error, comment: "最後に記事のページか画像を取れなかった理由。NULL は失敗していない"
      t.timestamps

      t.index :next_fetch_at
    end

    create_table :article_thumbnails, comment: "記事のサムネイル。使い回しの画像も、見分けるために残す" do |t|
      t.references :article, null: false, foreign_key: { on_delete: :cascade }, index: { unique: true },
                             comment: "画像を示した記事"
      t.binary :image, null: false, comment: "縮小した WebP の画像"
      t.string :original_digest, null: false, comment: "縮小する前の画像の SHA-256（16進）"
      t.timestamps

      t.index :original_digest
    end

    add_column :sources, :read_article_pages, :boolean, null: false, default: true,
                                                        comment: "RSS で足りないときに、記事のページも読むか"
  end
end
