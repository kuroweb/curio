class CreateReactions < ActiveRecord::Migration[8.1]
  def change
    create_table :reactions, comment: "記事への反応の1回ごとの記録。上書きせずに追記する" do |t|
      t.references :article, null: false, foreign_key: true
      t.string :kind, null: false,
                      comment: "opened は元のページを開いた、read は開かずに既読にした、unread は未読に戻した"
      t.datetime :created_at, null: false
    end
  end
end
