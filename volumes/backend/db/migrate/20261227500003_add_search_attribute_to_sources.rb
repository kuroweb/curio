class AddSearchAttributeToSources < ActiveRecord::Migration[8.1]
  def change
    add_column :sources, :search_attribute, :string, null: false, default: "title",
                                                     comment: "検索語を探す場所。title は投稿の題名、url は投稿のリンク先の URL。Hacker News でなければ使わない"

    change_column_comment :sources, :search_query,
                          from: "Hacker News の投稿の題名を探す検索語。NULL は、検索語で絞らないか、Hacker News でない",
                          to: "Hacker News の投稿を探す検索語。NULL は、検索語で絞らないか、Hacker News でない"
    %i[sources trial_fetches].each do |table|
      change_column_comment table, :url,
                            from: "取得する URL。フラグメントは除く。Hacker News では、検索語とポイントの下限から作る",
                            to: "取得する URL。フラグメントは除く。Hacker News では、検索の条件から作る"
    end
  end
end
