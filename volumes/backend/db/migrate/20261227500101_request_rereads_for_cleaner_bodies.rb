class RequestRereadsForCleanerBodies < ActiveRecord::Migration[8.1]
  # いまの抜き出しで読み直すと、本文から混ざった文が消えるか、なかった本文が出る記事。
  ARTICLE_IDS = [
    1, 6, 16, 18, 27, 158, 160, 161, 162, 163, 165, 166, 167, 168, 169, 229, 252, 302, 443, 467, 474, 478, 481, 487,
    494, 502, 526, 543, 547, 556, 565, 574, 578, 580, 582, 586, 588, 590, 595, 596, 599, 601, 603, 605, 607, 609, 622,
    623, 626, 629, 633, 808, 809, 812, 822, 860
  ].freeze

  # 入れ替わる前の worker が始めると、直す前の抜き出しで読むので、15分空ける。
  # 応答の本文が足りている記事は、予定を入れてもページを読まない。
  # 日本語訳と詳しい要点は、本文が変わると画面に出なくなるので、どちらかがある記事は読み直さない。
  def up
    execute <<~SQL.squish
      UPDATE article_previews
      SET page_read_at = NULL, attempt_count = 0, next_fetch_at = CURRENT_TIMESTAMP + INTERVAL '15 minutes'
      FROM articles LEFT JOIN article_contents ON article_contents.article_id = articles.id
      WHERE articles.id = article_previews.article_id
        AND articles.id IN (#{ARTICLE_IDS.join(', ')})
        AND articles.posted_at >= CURRENT_TIMESTAMP - INTERVAL '7 days'
        AND article_previews.page_read_at IS NOT NULL AND article_previews.next_fetch_at IS NULL
        AND (article_previews.excerpt IS NULL OR article_previews.image_url IS NULL
             OR COALESCE(char_length(article_contents.body), 0) < 1000)
        AND NOT EXISTS (SELECT 1 FROM article_reading_aids WHERE article_reading_aids.article_id = articles.id)
    SQL
  end

  def down; end
end
