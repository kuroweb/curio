class CreateSites < ActiveRecord::Migration[8.1]
  def change
    create_table :sites, comment: "接続の間隔を守る相手サイト。同じホストの情報源が共有する" do |t|
      t.string :host, null: false
      t.datetime :next_available_at, null: false, comment: "次に接続してよい時刻"
      t.datetime :leased_until, comment: "接続中の処理が使える期限。NULL は接続中でない"
      t.timestamps

      t.index :host, unique: true
    end
  end
end
