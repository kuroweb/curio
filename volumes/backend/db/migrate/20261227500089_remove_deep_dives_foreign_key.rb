class RemoveDeepDivesForeignKey < ActiveRecord::Migration[8.1]
  # テーブルは後で消す。それまでに紙面を組み直しても、残った行のせいで話題を消せなくならないようにする。
  def change
    remove_foreign_key :deep_dives, :edition_topics
  end
end
