class AddTrendingToSources < ActiveRecord::Migration[8.1]
  def change
    add_column :sources, :trending, :boolean, null: false, default: false,
                                              comment: "話題になってから記事が載る、トレンドの情報源か"
  end
end
