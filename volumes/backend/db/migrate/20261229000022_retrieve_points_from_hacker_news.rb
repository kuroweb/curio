class RetrievePointsFromHackerNews < ActiveRecord::Migration[8.1]
  def up
    rewrite_url(from: "created_at_i&", to: "created_at_i%2Cpoints&")
  end

  def down
    rewrite_url(from: "created_at_i%2Cpoints&", to: "created_at_i&")
  end

  private

  def rewrite_url(from:, to:)
    execute <<~SQL.squish
      UPDATE sources SET url = replace(url, #{connection.quote(from)}, #{connection.quote(to)}), etag = NULL, last_modified = NULL
      WHERE fetch_method = 'hacker_news'
    SQL
  end
end
