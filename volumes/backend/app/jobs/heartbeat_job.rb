# worker が定期タスクを処理できていることを記録する。失敗しても次の1分で動くので、再試行しない。
class HeartbeatJob < ApplicationJob
  def perform
    WorkerHeartbeat.record!
  end
end
