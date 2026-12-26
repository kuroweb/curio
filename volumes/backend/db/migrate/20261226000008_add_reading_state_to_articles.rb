class AddReadingStateToArticles < ActiveRecord::Migration[8.1]
  def change
    change_table :articles do |t|
      t.virtual :posted_at, type: :datetime, null: false, as: "LEAST(published_at, first_seen_at)", stored: true,
                            comment: "新着順の並びに使う日時。公開日時が不明か、初めて見た日時より後なら、初めて見た日時"
      t.datetime :read_at, comment: "既読にした日時。reactions の最後の記録と揃える。NULL は未読"

      t.index %i[posted_at id]
      t.index %i[posted_at id], where: "read_at IS NULL", name: "index_articles_on_posted_at_and_id_unread"
    end

    add_index :entries, %i[source_id article_id]
  end
end
