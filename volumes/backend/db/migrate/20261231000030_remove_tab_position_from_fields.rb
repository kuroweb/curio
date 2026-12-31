class RemoveTabPositionFromFields < ActiveRecord::Migration[8.1]
  def change
    remove_column :fields, :tab_position, :integer, comment: "利用者が選んだ、タブに並べる順番。1から始まる。NULL はタブに出さない"
    change_column_comment :fields, :excluded, from: "利用者が除外したタグ。記事と絞り込みに出さず、LLM が書いても付けない",
                                              to: "利用者が除外したタグ。記事に出さず、タブにも選べず、LLM が書いても付けない"
  end
end
