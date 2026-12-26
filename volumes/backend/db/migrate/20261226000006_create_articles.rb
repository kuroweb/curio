class CreateArticles < ActiveRecord::Migration[8.1]
  def change
    create_table :articles, comment: "同じ URL の掲載を1つに束ねた記事" do |t|
      t.text :normalized_url, comment: "表記の揺れと計測用のパラメータを除いた URL。NULL は URL のない記事"
      t.text :title, null: false
      t.datetime :published_at, comment: "相手サイトが示した公開日時。間違っていることもある。NULL は不明"
      t.datetime :first_seen_at, null: false, comment: "curio が初めて見た日時"
      t.timestamps

      t.index :normalized_url, unique: true
    end

    create_table :article_contents, comment: "記事の本文" do |t|
      t.references :article, null: false, foreign_key: true, index: { unique: true }
      t.text :body, null: false, comment: "HTML のタグを除いたテキスト"
      t.timestamps
    end

    create_table :entries, comment: "情報源への記事の掲載。同じ記事が複数の情報源に載ることがある" do |t|
      t.references :source, null: false, foreign_key: true, index: false
      t.references :article, null: false, foreign_key: true
      t.string :identifier, null: false,
                            comment: "guid:<GUID>、なければ url:<正規化した URL>、それもなければ hash:<内容の SHA-256>。長い値は SHA-256 にする"
      t.text :url, comment: "掲載された元の URL。NULL は URL のない掲載"
      t.text :title, null: false
      t.datetime :published_at, comment: "相手サイトが示した公開日時。NULL は不明"
      t.datetime :first_seen_at, null: false, comment: "この情報源で curio が初めて見た日時"
      t.timestamps

      t.index %i[source_id identifier], unique: true
    end
  end
end
