class CreateWorkerHeartbeats < ActiveRecord::Migration[8.1]
  def change
    create_table :worker_heartbeats do |t|
      t.datetime :processed_at, null: false
    end
  end
end
