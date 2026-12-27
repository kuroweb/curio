class CreateArticleReadingAids < ActiveRecord::Migration[8.1]
  def change
    create_table :article_reading_aids, comment: "記事を読む助けとして、頼まれてから LLM が書いた日本語訳か詳しい要点" do |t|
      t.references :article, null: false, foreign_key: true, index: false, comment: "読む記事"
      t.string :kind, null: false, comment: "translation は日本語訳、detailed_digest は詳しい要点"
      t.string :source_digest, null: false, comment: "材料にした本文の SHA-256（16進）。いまの本文と違えば、本文が変わる前に書いたもの"
      t.jsonb :content, comment: "LLM が書いたもの。translation は訳した本文（body）、detailed_digest は書いてあること（points）、" \
                                 "新しいこと（novelty）、言葉の補足（terms）。NULL は書き終えていない"
      t.text :error, comment: "書けなかった理由。NULL は失敗していない"
      t.datetime :started_at, comment: "NULL は始まっていない"
      t.datetime :finished_at, comment: "NULL は終わっていないか、途中で止まった"
      t.timestamps
      t.index %i[article_id kind], unique: true
    end

    change_column_comment :llm_calls, :purpose,
                          from: "edition は紙面、article_digest は記事の要点、topic_deep_dive は話題の深掘り、" \
                                "edition_recomposition は紙面の手動の組み直し、recomposed_topic_deep_dive は組み直した紙面の話題の深掘り",
                          to: "edition は紙面、article_digest は記事の要点、topic_deep_dive は話題の深掘り、" \
                              "edition_recomposition は紙面の手動の組み直し、recomposed_topic_deep_dive は組み直した紙面の話題の深掘り、" \
                              "article_translation は記事の日本語訳、article_detailed_digest は記事の詳しい要点"
  end
end
