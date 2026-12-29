class MakeFieldsManageable < ActiveRecord::Migration[8.1]
  def change
    add_column :fields, :excluded_at, :datetime, comment: "利用者が一覧と記事のラベルから外した日時。NULL は外していない"
    change_column_comment :fields, :name,
                          from: "LLM が最初に書いたとおりの名前", to: "LLM が最初に書いたとおりの名前か、利用者が変えた名前"

    create_table :field_aliases, comment: "LLM が書いたら、別の分野として扱う名前。利用者が変える前の名前と、まとめて無くなった分野の名前" do |t|
      t.references :field, null: false, foreign_key: true, comment: "この名前で付ける分野"
      t.text :name, null: false, comment: "変えるか、まとめる前の名前"
      t.text :normalized_name, null: false, index: { unique: true },
                               comment: "全角と半角、大文字と小文字、空白の違いを除いた名前。fields の normalized_name とも重ならない"
      t.datetime :created_at, null: false
    end
  end
end
