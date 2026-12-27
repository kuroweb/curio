class AddPageBodyToArticleContents < ActiveRecord::Migration[8.1]
  def change
    add_column :article_contents, :page_body, :text,
               comment: "記事のページから抜き出した段落。長いページでは途中まで。NULL は、読んでいないか、段落が見つかっていない"
    change_column_null :article_contents, :body, true
    # 戻すと page_body も消えるので、body のない行には何も残らない。
    reversible { |direction| direction.down { execute "DELETE FROM article_contents WHERE body IS NULL" } }
    change_column_comment :article_contents, :body,
                          from: "HTML のタグを除いたテキスト",
                          to: "取得した応答にあった本文か要約。HTML のタグを除いたテキスト。NULL は応答になかった"
  end
end
