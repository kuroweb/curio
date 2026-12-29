class AddExcludedToFields < ActiveRecord::Migration[8.1]
  def change
    add_column :fields, :excluded, :boolean, null: false, default: false,
                                             comment: "利用者が除外した分野。記事のラベルと絞り込みに出さず、LLM が書いても付けない"
    change_column_comment :fields, :name,
                          from: "LLM が最初に書いたとおりの名前", to: "LLM が最初に書いたとおりの名前か、利用者が付けた名前"
  end
end
