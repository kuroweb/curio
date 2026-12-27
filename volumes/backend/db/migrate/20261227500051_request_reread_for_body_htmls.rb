class RequestRereadForBodyHtmls < ActiveRecord::Migration[8.1]
  def change
    add_column :article_previews, :reread_requested, :boolean,
               null: false, default: false, comment: "記事のページを読み直し、本文の HTML だけを入れる予定があるか"

    reversible do |direction|
      direction.up do
        request_reread
        # 応答にあった本文の HTML を、次の取得ですでにある記事にも入れる。
        execute "UPDATE sources SET etag = NULL, last_modified = NULL, content_digest = NULL"
      end
    end
  end

  private

  # 入れ替わる前の worker が先に取り出すと、読み直さずに予定を消してしまうので、15分空ける。
  def request_reread
    execute <<~SQL.squish
      UPDATE article_previews
      SET reread_requested = TRUE, attempt_count = 0, next_fetch_at = CURRENT_TIMESTAMP + INTERVAL '15 minutes'
      FROM articles, article_contents
      WHERE articles.id = article_previews.article_id
        AND article_contents.article_id = article_previews.article_id
        AND articles.posted_at >= CURRENT_TIMESTAMP - INTERVAL '7 days'
        AND article_previews.page_read_at IS NOT NULL AND article_previews.next_fetch_at IS NULL
        AND article_contents.page_body IS NOT NULL
        AND article_contents.page_body_html IS NULL
        AND (articles.normalized_url LIKE 'https://x.com/i/status/%' OR NOT EXISTS (
          SELECT 1 FROM entries INNER JOIN sources ON sources.id = entries.source_id
          WHERE entries.article_id = articles.id AND NOT sources.read_article_pages
        ))
    SQL
  end
end
