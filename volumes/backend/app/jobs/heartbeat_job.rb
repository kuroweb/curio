# 失敗しても次の1分で動くので、再試行しない。
class HeartbeatJob < ApplicationJob
  def perform
    WorkerHeartbeat::Writer.call
  end
end
