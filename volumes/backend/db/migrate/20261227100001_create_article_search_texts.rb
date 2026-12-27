class CreateArticleSearchTexts < ActiveRecord::Migration[8.1]
  def change
    enable_extension "pg_trgm"

    # 古い版の情報源の削除はこの表を知らないので、記事と一緒に DB に消させる。
    create_table :article_search_texts, comment: "記事を言葉で探すためのテキスト" do |t|
      t.references :article, null: false, foreign_key: { on_delete: :cascade }, index: { unique: true },
                             comment: "探す記事"
      t.text :body, null: false,
                    comment: "題名、冒頭の文章、本文を改行でつなぎ、NFKC で正規化して小文字にし、ASCII でない文字を2つずつ並べ、英数字の並びの前に空白を入れたもの"
      t.timestamps

      t.index :body, using: :gin, opclass: :gin_trgm_ops
    end
  end
end
