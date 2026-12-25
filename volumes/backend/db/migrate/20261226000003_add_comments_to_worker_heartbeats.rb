class AddCommentsToWorkerHeartbeats < ActiveRecord::Migration[8.1]
  def change
    change_table_comment :worker_heartbeats, from: nil, to: "worker の稼働の記録。全ワーカーで1行だけを持つ"
    change_column_comment :worker_heartbeats, :processed_at, from: nil, to: "いずれかの worker が最後に定期タスクを処理した時刻"
  end
end
