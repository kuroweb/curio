class RemoveReadableBodiesFromArticleContents < ActiveRecord::Migration[8.1]
  def change
    remove_column :article_contents, :readable_body, :text,
                  comment: "取得した応答にあった本文を、見出し、箇条書き、コード、表、画像の形を残し、Markdown の印を付" \
                       "けて1行に1つずつ書いたもの。20,000文字まで。NULL は、応答になかったか、要約とみなした"
    remove_column :article_contents, :page_readable_body, :text,
                  comment: "記事のページの本文を、readable_body と同じ書式で書いたもの。20,000文字まで。NU" \
                       "LL は、読んでいないか、本文が見つかっていないか、形を残さずに取り出した"
  end
end
