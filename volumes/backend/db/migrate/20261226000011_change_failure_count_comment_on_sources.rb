class ChangeFailureCountCommentOnSources < ActiveRecord::Migration[8.1]
  def change
    change_column_comment :sources, :failure_count, from: "連続で失敗した回数", to: "連続で失敗した回数。プロキシの失敗は数えない"
  end
end
