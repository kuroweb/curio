class RemoveRereadRequestedFromArticlePreviews < ActiveRecord::Migration[8.1]
  def change
    remove_column :article_previews, :reread_requested, :boolean,
                  null: false, default: false, comment: "記事のページを読み直し、本文の HTML だけを入れる予定があるか"
  end
end
