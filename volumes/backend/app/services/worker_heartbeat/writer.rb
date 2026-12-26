class WorkerHeartbeat
  class Writer
    def self.call(...)
      new(...).call
    end

    # ジョブが重なって動いても行が増えないよう、全ワーカーで同じ1行を上書きする。
    def call
      WorkerHeartbeat.upsert({ id: SINGLETON_ID, processed_at: Time.current }) # rubocop:disable Rails/SkipsModelValidations -- 検証する項目がない
    end
  end
end
