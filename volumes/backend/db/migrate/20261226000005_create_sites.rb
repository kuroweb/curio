class CreateSites < ActiveRecord::Migration[8.1]
  def change
    create_table :sites, comment: "接続の間隔を守る相手サイト。同じホストの情報源が共有する" do |t|
      t.string :host, null: false
      t.datetime :next_available_at, null: false, comment: "次に接続してよい時刻"
      t.datetime :leased_until, comment: "接続中の処理が使える期限。NULL は接続中でない"
      t.datetime :last_turn_at, comment: "接続を待つ処理に最後に割り当てた順番の時刻。NULL は割り当てたことがない"
      t.timestamps

      t.index :host, unique: true
    end
  end
end
