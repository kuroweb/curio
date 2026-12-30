class RemoveKindFromArticleDigests < ActiveRecord::Migration[8.1]
  def change
    remove_column :article_digests, :kind, :string,
                  comment: "LLM が選んだ記事の種類。release はリリース、incident は障害・脆弱性、news はニュース、guide は解説、" \
                           "experience は体験談、opinion は意見、research は研究・調査、tool はツール・作品。NULL は、選んでいないか、どれにも当たらない"
  end
end
