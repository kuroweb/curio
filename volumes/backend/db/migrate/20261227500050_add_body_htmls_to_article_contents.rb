class AddBodyHtmlsToArticleContents < ActiveRecord::Migration[8.1]
  def change
    change_table :article_contents, bulk: true do |t|
      t.text :body_html, comment: "取得した応答にあった本文を、許可したタグと属性だけで組み立て直した HTML。" \
                                  "文字の数で20,000文字まで。NULL は、応答になかったか、要約とみなした"
      t.text :page_body_html, comment: "記事のページの本文を、body_html と同じ形で書いたもの。続きのページの分も含む。" \
                                       "文字の数で20,000文字まで。NULL は、読んでいないか、本文が見つかっていない"
    end
    add_column :article_previews, :next_page_url, :text,
               comment: "まだ読んでいない、記事の続きのページの URL。NULL は続きがない"
  end
end
