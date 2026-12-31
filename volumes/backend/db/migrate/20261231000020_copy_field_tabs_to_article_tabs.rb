class CopyFieldTabsToArticleTabs < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL.squish
      INSERT INTO article_tabs (name, position, created_at, updated_at)
      SELECT name, tab_position, now(), now() FROM fields WHERE tab_position IS NOT NULL ORDER BY tab_position
    SQL
    execute <<~SQL.squish
      INSERT INTO article_tab_fields (article_tab_id, field_id, created_at)
      SELECT article_tabs.id, fields.id, now() FROM fields JOIN article_tabs ON article_tabs.position = fields.tab_position
    SQL
  end

  def down
    execute "DELETE FROM article_tabs"
  end
end
