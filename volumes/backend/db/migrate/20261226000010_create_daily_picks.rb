class CreateDailyPicks < ActiveRecord::Migration[8.1]
  def change
    create_table :daily_picks, comment: "その日に読む分として選んだ記事" do |t|
      t.date :picked_on, null: false, comment: "日本時間の日付"
      t.integer :position, null: false, comment: "その日の中での順番。1から始まる"
      t.references :article, null: false, foreign_key: true
      t.datetime :created_at, null: false

      t.index %i[picked_on position], unique: true
      t.index %i[picked_on article_id], unique: true
    end
  end
end
