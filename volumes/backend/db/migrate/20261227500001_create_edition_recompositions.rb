class CreateEditionRecompositions < ActiveRecord::Migration[8.1]
  def change
    create_table :edition_recompositions, comment: "紙面の手動の組み直しの1回ごとの記録" do |t|
      t.date :issued_on, null: false, index: { unique: true, where: "finished_at IS NULL" }, comment: "組む紙面の日付。日本時間"
      t.text :error, comment: "組めなかった理由。NULL は失敗していない"
      t.datetime :started_at, comment: "NULL は始まっていない"
      t.datetime :finished_at, comment: "NULL は終わっていないか、途中で止まった"
      t.timestamps
    end

    change_column_comment :llm_calls, :purpose,
                          from: "edition は紙面、article_digest は記事の要点、topic_deep_dive は話題の深掘り",
                          to: "edition は紙面、article_digest は記事の要点、topic_deep_dive は話題の深掘り、" \
                              "edition_recomposition は紙面の手動の組み直し、recomposed_topic_deep_dive は組み直した紙面の話題の深掘り"
    change_column_comment :llm_calls, :edition_id, from: "組もうとした紙面。NULL は紙面を組む呼び出しではない",
                                                   to: "組もうとした紙面。NULL は定期の実行で紙面を組む呼び出しではない"
    change_column_comment :llm_calls, :edition_topic_id, from: "深掘りしようとした話題。NULL は深掘りではない",
                                                         to: "深掘りしようとした話題。NULL は深掘りではないか、紙面の組み直しで話題が消えた"
  end
end
