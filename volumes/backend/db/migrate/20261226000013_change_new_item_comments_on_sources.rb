class ChangeNewItemCommentsOnSources < ActiveRecord::Migration[8.1]
  def change
    change_column_comment :sources, :new_item_count,
                          from: "最後に成功した取得での新着の件数", to: "最後に読み取れた取得での新着の件数。変更がなければ 0"
    change_column_comment :sources, :all_items_new,
                          from: "最後に成功した取得が全件新着で、取りこぼした疑いがあるか", to: "最後に読み取れた取得が全件新着で、取りこぼした疑いがあるか"
  end
end
