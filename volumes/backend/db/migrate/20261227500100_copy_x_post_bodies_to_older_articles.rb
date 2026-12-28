class CopyXPostBodiesToOlderArticles < ActiveRecord::Migration[8.1]
  # X のポストの URL を揃える前に取得した記事は、本文のないポストのページを読んでいる。
  # 同じポストを読んだ記事の本文を写し、X には取りに行かない。
  def up
    execute <<~SQL.squish
      INSERT INTO article_contents (article_id, page_body, page_body_html, created_at, updated_at)
      SELECT articles.id, article_contents.page_body, article_contents.page_body_html, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
      FROM articles
      INNER JOIN articles AS posts
        ON posts.normalized_url = 'https://x.com/i/status/' || substring(articles.normalized_url FROM '/status/([0-9]+)')
      INNER JOIN article_contents ON article_contents.article_id = posts.id
      WHERE articles.normalized_url ~ '^https://(www[.]|mobile[.])?(x|twitter)[.]com/[A-Za-z0-9_]+/status/[0-9]+'
        AND posts.id <> articles.id
        AND article_contents.page_body_html IS NOT NULL
      ON CONFLICT (article_id) DO UPDATE
      SET page_body = EXCLUDED.page_body, page_body_html = EXCLUDED.page_body_html, updated_at = EXCLUDED.updated_at
      WHERE article_contents.page_body_html IS NULL
    SQL
  end

  def down; end
end
