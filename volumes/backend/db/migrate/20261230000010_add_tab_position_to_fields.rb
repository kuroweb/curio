class AddTabPositionToFields < ActiveRecord::Migration[8.1]
  def change
    add_column :fields, :tab_position, :integer, comment: "利用者が選んだ、タブに並べる順番。1から始まる。NULL はタブに出さない"
  end
end
