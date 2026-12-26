class WorkerHeartbeat < ApplicationRecord
  SINGLETON_ID = 1

  def self.last_processed_at
    where(id: SINGLETON_ID).pick(:processed_at)
  end
end
