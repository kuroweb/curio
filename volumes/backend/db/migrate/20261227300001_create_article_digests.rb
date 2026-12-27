class CreateArticleDigests < ActiveRecord::Migration[8.1]
  def change
    # 古い版の情報源の削除はこの表を知らないので、記事と一緒に DB に消させる。
    create_table :article_digests, comment: "記事に何が書いてあるかを、LLM が日本語でまとめた要点" do |t|
      t.references :article, null: false, foreign_key: { on_delete: :cascade }, index: { unique: true },
                             comment: "まとめた記事"
      t.text :title, comment: "日本語に訳した題名。NULL は、書き終えていないか、元の題名が日本語か、訳さずに残す題名"
      t.text :summary, comment: "要点。NULL は、書き終えていないか、材料が足りずに書けない"
      t.integer :attempt_count, null: false, default: 0, comment: "LLM に渡した回数"
      t.datetime :finished_at, comment: "書けるかどうかが決まった日時。NULL は決まっていない"
      t.timestamps
    end
  end
end
