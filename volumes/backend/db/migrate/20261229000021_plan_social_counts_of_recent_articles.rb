class PlanSocialCountsOfRecentArticles < ActiveRecord::Migration[8.1]
  # 情報源の応答にもう載っていない記事にも、数を取りに行く予定を入れる。
  def up
    execute <<~SQL.squish
      INSERT INTO article_social_counts (article_id, kind, next_fetch_at, created_at, updated_at)
      SELECT articles.id, kinds.kind, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
      FROM articles
      INNER JOIN (VALUES ('zenn_like', '^https?://zenn[.]dev/[^/?#]+/articles/[0-9a-z_-]+/?([?#]|$)'),
                         ('qiita_like', '^https?://qiita[.]com/[^/?#]+/items/[0-9a-f]+/?([?#]|$)')) AS kinds (kind, url)
        ON articles.normalized_url ~ kinds.url
      WHERE articles.first_seen_at >= CURRENT_TIMESTAMP - INTERVAL '7 days'
      ON CONFLICT DO NOTHING
    SQL
  end

  def down; end
end
