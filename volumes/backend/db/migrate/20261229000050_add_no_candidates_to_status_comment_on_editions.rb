class AddNoCandidatesToStatusCommentOnEditions < ActiveRecord::Migration[8.1]
  def change
    change_column_comment :editions, :status,
                          from: "composing は組んでいる途中、published は組み終えた、not_configured は Claude のトークンが未設定、" \
                                "failed は決めた回数だけ失敗した",
                          to: "composing は組んでいる途中、published は組み終えた、no_candidates は候補の記事がまだない、" \
                              "not_configured は Claude のトークンが未設定、failed は決めた回数だけ失敗した"
  end
end
