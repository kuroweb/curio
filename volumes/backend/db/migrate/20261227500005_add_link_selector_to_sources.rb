class AddLinkSelectorToSources < ActiveRecord::Migration[8.1]
  def change
    comment = "一覧のページで、記事へのリンクに当てはまる CSS セレクター。NULL は Web ページでない"
    add_column :sources, :link_selector, :string, comment: comment
    add_column :trial_fetches, :link_selector, :string, comment: comment

    change_column_comment :sources, :fetch_method,
                          from: "取得方法。rss は RSS と Atom の両方、hacker_news は Hacker News の投稿の検索",
                          to: "取得方法。rss は RSS と Atom の両方、html は記事の一覧の Web ページ、hacker_news は Hacker News の投稿の検索"
  end
end
