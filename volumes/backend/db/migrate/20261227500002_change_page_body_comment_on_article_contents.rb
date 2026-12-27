class ChangePageBodyCommentOnArticleContents < ActiveRecord::Migration[8.1]
  def change
    change_column_comment :article_contents, :page_body,
                          from: "記事のページから抜き出した段落。長いページでは途中まで。NULL は、読んでいないか、段落が見つかっていない",
                          to: "記事のページから抜き出した本文。長いページでは途中まで。NULL は、読んでいないか、本文が見つかっていない"
  end
end
