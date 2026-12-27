class RequestReadsForBodyHtmls < ActiveRecord::Migration[8.1]
  def up
    # 応答の本文が長いのでページを読まず、HTML を入れる前に情報源の一覧から外れた記事には、画面に出す本文がない。
    request_reads(<<~SQL.squish)
      article_previews.page_read_at IS NULL
      AND article_contents.body_html IS NULL AND article_contents.page_body_html IS NULL
    SQL
    # Togetter のまとめの見出しと文は、本文の HTML に入っていない。
    request_reads(<<~SQL.squish)
      article_previews.page_read_at IS NOT NULL AND articles.normalized_url LIKE 'https://togetter.com/li/%'
    SQL
  end

  def down; end

  private

  # 入れ替わる前の worker が始めると途中で止められるので、15分空ける。
  def request_reads(condition)
    execute <<~SQL.squish
      UPDATE article_previews
      SET reread_requested = TRUE, attempt_count = 0, next_fetch_at = CURRENT_TIMESTAMP + INTERVAL '15 minutes'
      FROM articles, article_contents
      WHERE articles.id = article_previews.article_id
        AND article_contents.article_id = article_previews.article_id
        AND articles.posted_at >= CURRENT_TIMESTAMP - INTERVAL '7 days'
        AND article_previews.next_fetch_at IS NULL
        AND #{condition}
        AND NOT EXISTS (
          SELECT 1 FROM entries INNER JOIN sources ON sources.id = entries.source_id
          WHERE entries.article_id = articles.id
            AND (NOT sources.read_article_pages OR entries.url LIKE 'https://news.ycombinator.com/item?id=%')
        )
    SQL
  end
end
