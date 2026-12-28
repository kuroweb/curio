class RemoveEditionTopicIdFromLlmCalls < ActiveRecord::Migration[8.1]
  def change
    remove_index :llm_calls, :edition_topic_id, unique: true
    remove_column :llm_calls, :edition_topic_id, :bigint,
                  comment: "深掘りしようとした話題。NULL は深掘りではないか、紙面の組み直しで話題が消えた"
  end
end
