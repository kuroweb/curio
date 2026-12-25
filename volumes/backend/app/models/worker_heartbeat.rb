# ジョブが重なって動いても行が増えないよう、全ワーカーで同じ1行を上書きする。
class WorkerHeartbeat < ApplicationRecord
  SINGLETON_ID = 1

  def self.record!
    upsert({ id: SINGLETON_ID, processed_at: Time.current }) # rubocop:disable Rails/SkipsModelValidations -- 検証する項目がない
  end

  def self.last_processed_at
    where(id: SINGLETON_ID).pick(:processed_at)
  end
end
