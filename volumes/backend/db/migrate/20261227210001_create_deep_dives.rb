class CreateDeepDives < ActiveRecord::Migration[8.1]
  def change
    create_table :deep_dives, comment: "紙面の話題の深掘り。段落は、文章（text）と、もとになった記事の ID（article_ids）の組" do |t|
      t.references :edition_topic, null: false, foreign_key: true, index: { unique: true }, comment: "深掘りした話題"
      t.jsonb :what_happened, null: false, comment: "LLM が書いた、何が起きたか。段落の配列"
      t.jsonb :what_changes, null: false, comment: "LLM が書いた、何が変わるか。段落の配列。空は、記事に書かれていない"
      t.jsonb :who_is_affected, null: false, comment: "LLM が書いた、誰に関係するか。段落の配列。空は、記事に書かれていない"
      t.jsonb :differences, null: false,
                            comment: "LLM が書いた、記事ごとの違い。記事の ID（article_id）と文章（text）の組の配列。空は、比べる記事がないか、違いがない"
      t.datetime :created_at, null: false
    end

    # 1つの話題につき1回しか呼ばないことを、DB でも守る。
    add_reference :llm_calls, :edition_topic, foreign_key: true, index: { unique: true },
                                              comment: "深掘りしようとした話題。NULL は深掘りではない"
  end
end
