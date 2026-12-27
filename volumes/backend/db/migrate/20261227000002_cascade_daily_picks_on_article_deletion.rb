# daily_picks を使わない版の情報源の削除でも、記事を消せるようにする。
class CascadeDailyPicksOnArticleDeletion < ActiveRecord::Migration[8.1]
  def change
    remove_foreign_key :daily_picks, :articles
    add_foreign_key :daily_picks, :articles, on_delete: :cascade
  end
end
