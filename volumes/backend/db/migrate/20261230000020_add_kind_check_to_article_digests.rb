class AddKindCheckToArticleDigests < ActiveRecord::Migration[8.1]
  def change
    add_check_constraint :article_digests,
                         "kind IN ('release', 'incident', 'news', 'guide', 'experience', 'opinion', 'research', 'tool')",
                         name: "article_digests_kind_defined"
    change_column_comment :article_digests, :kind,
                          from: "LLM が選んだ記事の種類。release はリリース、incident は障害・脆弱性、news はニュース、guide は解説、" \
                                "experience は体験談、opinion は意見、research は研究・調査、tool はツール・作品。" \
                                "NULL は、選んでいないか、どれにも当たらない",
                          to: "LLM が選んだ記事の種類。NULL は、選んでいないか、どれにも当たらない"
  end
end
