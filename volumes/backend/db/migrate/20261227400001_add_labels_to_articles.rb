class AddLabelsToArticles < ActiveRecord::Migration[8.1]
  def change
    change_table :article_digests, bulk: true do |t|
      t.string :kind,
               comment: "LLM が選んだ記事の種類。release はリリース、incident は障害・脆弱性、news はニュース、guide は解説、" \
                        "experience は体験談、opinion は意見、research は研究・調査、tool はツール・作品。NULL は、選んでいないか、どれにも当たらない"
      t.datetime :labeled_at, comment: "種類と分野を付けるかどうかが決まった日時。NULL は決まっていない"
    end

    create_table :fields, comment: "記事が何についてのものかを表す分野" do |t|
      t.text :name, null: false, comment: "LLM が最初に書いたとおりの名前"
      t.text :normalized_name, null: false, index: { unique: true }, comment: "全角と半角、大文字と小文字、空白の違いを除いた名前"
      t.timestamps
    end

    # 古い版の情報源の削除はこの表を知らないので、記事と一緒に DB に消させる。
    create_table :article_fields, comment: "記事に付けた分野" do |t|
      t.references :article, null: false, foreign_key: { on_delete: :cascade }, index: false, comment: "分野を付けた記事"
      t.references :field, null: false, foreign_key: true, comment: "付けた分野"
      t.integer :position, null: false, comment: "記事の中での順番。1は最も当てはまる分野"
      t.datetime :created_at, null: false

      t.index %i[article_id field_id], unique: true
    end
  end
end
