class AddMissingColumnComments < ActiveRecord::Migration[8.1]
  COMMENTS = {
    article_contents: { article_id: "本文を抜き出した記事" },
    articles: { title: "最後に取得したときの題名" },
    daily_picks: { article_id: "選んだ記事" },
    entries: { source_id: "記事を載せた情報源", article_id: "掲載を束ねた記事", title: "この情報源に載った題名" },
    fetch_histories: { source_id: "取得した情報源" },
    fetch_results: { source_id: "取得した情報源" },
    reactions: { article_id: "反応を付けた記事" },
    sites: { host: "ホスト名。小文字にし、末尾の「.」は除く" },
    sources: {
      name: "利用者が付けた名前",
      url: "RSS か Atom の URL。フラグメントは除く",
      next_fetch_at: "次に取得する予定の時刻。休止中は、再開したときにこの時刻から予定に戻る"
    },
    trial_fetches: { url: "取得する RSS か Atom の URL。フラグメントは除く" }
  }.freeze

  def change
    COMMENTS.each do |table, columns|
      columns.each { |column, comment| change_column_comment table, column, from: nil, to: comment }
    end
  end
end
