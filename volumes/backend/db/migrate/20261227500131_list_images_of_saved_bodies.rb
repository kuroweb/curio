class ListImagesOfSavedBodies < ActiveRecord::Migration[8.1]
  # 保存してある本文の画像を、大きさを調べる対象にする。記事のページは読み直さない。
  # 画面に出すほうの本文から、記事ごとにSVG を除いて先頭の20枚までを選ぶ。
  def up
    execute <<~SQL.squish
      INSERT INTO article_images (article_id, url, next_fetch_at, created_at, updated_at)
      SELECT article_id, url, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP
      FROM (
        SELECT bodies.article_id, replace(replace(images.match[1], '&quot;', '"'), '&amp;', '&') AS url,
               row_number() OVER (PARTITION BY bodies.article_id ORDER BY min(images.position)) AS position
        FROM (
          SELECT article_contents.article_id,
                 CASE WHEN COALESCE(char_length(regexp_replace(body_html, '<[^>]*>', '', 'g')), -1)
                           >= COALESCE(char_length(regexp_replace(page_body_html, '<[^>]*>', '', 'g')), -1)
                      THEN body_html ELSE page_body_html END AS html
          FROM article_contents INNER JOIN articles ON articles.id = article_contents.article_id
          WHERE articles.posted_at >= CURRENT_TIMESTAMP - INTERVAL '7 days'
        ) AS bodies
        CROSS JOIN LATERAL regexp_matches(bodies.html, '<img src="([^"]*)" alt="[^"]*">', 'g')
          WITH ORDINALITY AS images(match, position)
        WHERE images.match[1] !~* '[.]svg([?#]|$)'
        GROUP BY bodies.article_id, images.match[1]
      ) AS listed
      WHERE position <= 20
      ON CONFLICT DO NOTHING
    SQL
  end

  def down; end
end
