class RefetchSourcesForBodyImages < ActiveRecord::Migration[8.1]
  def change
    comment = "取得した応答にあった本文を、見出し、箇条書き、コード、表の形を残し、Markdown の印を付けて1行に1つずつ書いたもの。" \
              "20,000文字まで。NULL は、応答になかったか、要約とみなした"
    change_column_comment :article_contents, :readable_body,
                          from: comment, to: comment.sub("コード、表の形", "コード、表、画像の形")

    # 画像を入れた本文を、次の取得ですでにある記事にも入れる。
    reversible do |direction|
      direction.up { execute "UPDATE sources SET etag = NULL, last_modified = NULL, content_digest = NULL" }
    end
  end
end
