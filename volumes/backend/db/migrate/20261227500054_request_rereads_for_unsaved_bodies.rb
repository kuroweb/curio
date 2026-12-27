class RequestRereadsForUnsavedBodies < ActiveRecord::Migration[8.1]
  # 記事のページから読んだ本文を保存する版を production に出した日時。
  BODY_SAVED_FROM = "2026-12-27 09:49:00+00".freeze

  # それより前に読んだページは、本文がどこにも残っていない。
  # 入れ替わる前の worker が始めると途中で止められるので、15分空ける。
  def up
    execute <<~SQL.squish
      UPDATE article_previews
      SET reread_requested = TRUE, attempt_count = 0, next_fetch_at = CURRENT_TIMESTAMP + INTERVAL '15 minutes'
      FROM articles LEFT JOIN article_contents ON article_contents.article_id = articles.id
      WHERE articles.id = article_previews.article_id
        AND articles.posted_at >= CURRENT_TIMESTAMP - INTERVAL '7 days'
        AND article_previews.page_read_at < '#{BODY_SAVED_FROM}' AND article_previews.next_fetch_at IS NULL
        AND article_contents.page_body IS NULL
        AND article_contents.body_html IS NULL AND article_contents.page_body_html IS NULL
        AND NOT EXISTS (
          SELECT 1 FROM entries INNER JOIN sources ON sources.id = entries.source_id
          WHERE entries.article_id = articles.id
            AND (NOT sources.read_article_pages OR entries.url LIKE 'https://news.ycombinator.com/item?id=%')
        )
    SQL
  end

  def down; end
end
