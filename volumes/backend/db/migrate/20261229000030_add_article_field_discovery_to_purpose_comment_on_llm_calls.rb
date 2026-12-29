class AddArticleFieldDiscoveryToPurposeCommentOnLlmCalls < ActiveRecord::Migration[8.1]
  def change
    change_column_comment :llm_calls, :purpose,
                          from: "edition は紙面、article_digest は記事の要点、topic_deep_dive は話題の深掘り、" \
                                "edition_recomposition は紙面の手動の組み直し、recomposed_topic_deep_dive は組み直した紙面の話題の深掘り、" \
                                "article_translation は記事の日本語訳、article_detailed_digest は記事の詳しい要点",
                          to: "edition は紙面、article_digest は記事の要点、topic_deep_dive は話題の深掘り、" \
                              "edition_recomposition は紙面の手動の組み直し、recomposed_topic_deep_dive は組み直した紙面の話題の深掘り、" \
                              "article_translation は記事の日本語訳、article_detailed_digest は記事の詳しい要点、" \
                              "article_field_discovery は新しい分野を探す呼び出し"
  end
end
