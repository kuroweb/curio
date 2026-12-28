class AddPageErrorToArticlePreviews < ActiveRecord::Migration[8.1]
  def change
    add_column :article_previews, :page_error, :text,
               comment: "記事のページを読めずにあきらめた理由。続きのページは含まない。NULL はあきらめていない"

    reversible do |direction|
      direction.up { copy_page_errors }
    end
  end

  private

  # last_error には画像を取れなかった理由も入るので、画像の失敗ではないと分かるものだけを写す。
  def copy_page_errors
    execute <<~SQL.squish
      UPDATE article_previews
      SET page_error = last_error
      WHERE page_read_at IS NOT NULL
        AND last_error IS NOT NULL AND last_error <> '記事のページが示す画像の URL を使えません'
        AND (image_url IS NULL
             OR EXISTS (SELECT 1 FROM article_thumbnails WHERE article_thumbnails.article_id = article_previews.article_id))
    SQL
  end
end
