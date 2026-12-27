class AddPurposeToLlmCalls < ActiveRecord::Migration[8.1]
  def change
    add_column :llm_calls, :purpose, :string, null: false, default: "edition",
                                              comment: "edition は紙面、article_digest は記事の要点、topic_deep_dive は話題の深掘り"
    change_column_null :llm_calls, :edition_id, true
    change_column_comment :llm_calls, :edition_id, from: "組もうとした紙面", to: "組もうとした紙面。NULL は紙面を組む呼び出しではない"
    change_column_comment :llm_calls, :error, from: "紙面にできなかった理由。NULL は失敗していない",
                                              to: "結果を使えなかった理由。NULL は失敗していない"
    add_check_constraint :llm_calls, "purpose <> 'edition' OR edition_id IS NOT NULL",
                         name: "llm_calls_edition_id_required_for_edition"
  end
end
