class CreateExcludedSites < ActiveRecord::Migration[8.1]
  def change
    create_table :excluded_sites, comment: "記事を取り込まないサイト" do |t|
      t.string :domain, null: false, index: { unique: true },
                        comment: "ドメイン。サブドメインも含めて当てはめる。小文字で、先頭の「www.」と末尾の「.」は除く"
      t.timestamps
    end
  end
end
