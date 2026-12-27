class AddHackerNewsToSources < ActiveRecord::Migration[8.1]
  def change
    change_table :sources do |t|
      t.string :search_query, comment: "Hacker News の投稿の題名を探す検索語。NULL は、検索語で絞らないか、Hacker News でない"
      t.integer :min_points, comment: "Hacker News の投稿のポイントの下限。NULL は Hacker News でない"
    end
    add_column :trial_fetches, :fetch_method, :string, null: false, default: "rss", comment: "取得方法。値は sources と同じ"

    change_column_comment :sources, :fetch_method,
                          from: "取得方法。rss は RSS と Atom の両方", to: "取得方法。rss は RSS と Atom の両方、hacker_news は Hacker News の投稿の検索"
    change_column_comment :sources, :url,
                          from: "RSS か Atom の URL。フラグメントは除く",
                          to: "取得する URL。フラグメントは除く。Hacker News では、検索語とポイントの下限から作る"
    change_column_comment :sources, :read_article_pages,
                          from: "RSS で足りないときに、記事のページも読むか", to: "取得した応答で足りないときに、記事のページも読むか"
    change_column_comment :trial_fetches, :url,
                          from: "取得する RSS か Atom の URL。フラグメントは除く",
                          to: "取得する URL。フラグメントは除く。Hacker News では、検索語とポイントの下限から作る"
  end
end
