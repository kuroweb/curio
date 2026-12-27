class AddSavedAtToArticles < ActiveRecord::Migration[8.1]
  def change
    add_column :articles, :saved_at, :datetime, comment: "「あとで読む」に取っておいた日時。NULL は取っておいていない"
    add_index :articles, %i[saved_at id], where: "saved_at IS NOT NULL"
  end
end
