class CreateArticleTabs < ActiveRecord::Migration[8.1]
  def change
    create_table :article_tabs, comment: "名前を付けた記事の集まり。選んだタグか情報源の、どれかに当たる記事が入る" do |t|
      t.text :name, null: false, comment: "利用者が付けた名前"
      t.integer :position, null: false, comment: "並べる順番。1から始まる"
      t.timestamps
    end

    create_table :article_tab_fields, comment: "タブに選んだタグ" do |t|
      t.references :article_tab, null: false, foreign_key: { on_delete: :cascade }, index: false, comment: "タグを選んだタブ"
      t.references :field, null: false, foreign_key: true, comment: "選んだタグ"
      t.datetime :created_at, null: false

      t.index %i[article_tab_id field_id], unique: true
    end

    # 古い版の情報源の削除はこの表を知らないので、情報源と一緒に DB に消させる。
    create_table :article_tab_sources, comment: "タブに選んだ情報源" do |t|
      t.references :article_tab, null: false, foreign_key: { on_delete: :cascade }, index: false, comment: "情報源を選んだタブ"
      t.references :source, null: false, foreign_key: { on_delete: :cascade }, comment: "選んだ情報源"
      t.datetime :created_at, null: false

      t.index %i[article_tab_id source_id], unique: true
    end
  end
end
